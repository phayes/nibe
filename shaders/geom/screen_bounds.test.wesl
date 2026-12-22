// Generated from src/shaders/geom/screen_bounds.test.wesl.j2. Do not edit.
// Checks screen bounds of boxes and spheres against points sampled across each
// shape, projected without using the bounds' matrix. Also checks the near plane
// and camera limits, empty boxes, and inputs whose clip coordinates cancel.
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

// Every projection has its near plane at 0.5 and any far plane at 16.5. These
// planes, the scales below and the shapes' transforms make every matrix entry
// exact, so the matrix describes the same camera as `project`.
const near = 0.5;
const far = 16.5;

fn is_reversed(kind: u32) -> bool {
    return kind == perspective_reversed || kind == perspective_infinite_reversed
        || kind == orthographic_reversed;
}

fn is_orthographic(kind: u32) -> bool {
    return kind == orthographic || kind == orthographic_reversed;
}

// Returns the depth of a point at distance `d` in front of the camera.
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

// Returns the UV and depth of a view-space point from similar triangles.
fn project(kind: u32, view: vec3f) -> vec3f {
    let d = -view.z;
    if is_orthographic(kind) {
        return vec3f(0.5625 + 0.125 * view.x, 0.5 - 0.25 * view.y, depth_at(kind, d));
    }
    return vec3f(0.5 + 0.375 * view.x / d, 0.5 - 0.625 * view.y / d, depth_at(kind, d));
}

// Returns the clip matrix for the same camera as `project`.
fn clip_from_view(kind: u32) -> mat4x4f {
    // The depth row holds (a, b), for clip z of `a * z + b`.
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

// A shape's placement in view space, and its extents in local space.
struct Placement {
    linear: mat3x3f,
    translation: vec3f,
    box: Box_3d_f32,
    centre: vec3f,
    radius: f32,
}

// Returns one of four placements in front of the near plane:
//
// 0. Tilted, near the middle of the view.
// 1. Tilted and far from its own origin, crossing the far plane.
// 2. Axis-aligned, with its front about 0.002 beyond the near plane.
// 3. Tilted, mirrored and scaled unevenly.
fn placement(index: u32) -> Placement {
    // A rotation about a diagonal axis, scaled by 0.75 to keep it exact.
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

// Problems found when comparing bounds with sampled points.
const not_bounded = 1u;
const point_outside_rect = 2u;
const point_nearer_than_depth = 4u;
const rect_too_large = 8u;
const depth_too_near = 16u;

// Set once all points are checked. A run that the GPU abandons leaves zeros, so
// tests expect this flag alone rather than 0.
const completed = 32u;

// Returns the problems that a point with this UV and depth shows.
fn point_problems(kind: u32, bounds: ScreenBounds, point: vec3f) -> u32 {
    let nearer = select(
            (point.z < bounds.nearest_depth),
            (point.z > bounds.nearest_depth),
            is_reversed(kind),
        );
    return select(point_outside_rect, 0u, box_contains_point_2d_f32(bounds.rect, point.xy))
        | select(0u, point_nearer_than_depth, nearer);
}

// Samples a box on a 17 × 17 × 17 grid that includes its corners, and returns
// every problem found.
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

    // The samples include the corners, so they reach the true bounds. The
    // margin here is at most a few times 2^-19 relative to coordinates of up to
    // about 10 clip units; allow 2^-14.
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

// Samples a sphere's surface about every 1.4 degrees, and returns every problem
// found, with `completed`.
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

    // Find the centre's distance `d`, and how far the sphere reaches towards the
    // camera.
    let row = vec3f(at.linear[0].z, at.linear[1].z, at.linear[2].z);
    let d = -(dot(row, at.centre) + at.translation.z);
    let reach = at.radius * length(row);

    // The documented excess, plus 0.2% for the gaps between samples.
    let excess = select(sqrt((d + reach) / (d - reach)), 1.0, is_orthographic(kind));
    let size = bounds.rect.high - bounds.rect.low;
    let tight = all(size <= 1.002 * excess * (covered.high - covered.low));
    problems |= select(rect_too_large, 0u, tight);

    // The nearest depth is that of the sphere's nearest point.
    let nearest = depth_at(kind, d - reach);
    problems |= select(
            depth_too_near,
            0u,
            approx_eq_abs_f32(bounds.nearest_depth, nearest, 0.00006103515625),
        );
    return problems | completed;
}

// Each component holds the flags for one placement; see `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective() -> vec4u {
    return vec4u(
            sphere_problems(perspective, 0u),
            sphere_problems(perspective, 1u),
            sphere_problems(perspective, 2u),
            sphere_problems(perspective, 3u),
        );
}

// Each component holds the flags for one placement; see `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective_infinite() -> vec4u {
    return vec4u(
            sphere_problems(perspective_infinite, 0u),
            sphere_problems(perspective_infinite, 1u),
            sphere_problems(perspective_infinite, 2u),
            sphere_problems(perspective_infinite, 3u),
        );
}

// Each component holds the flags for one placement; see `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective_reversed() -> vec4u {
    return vec4u(
            sphere_problems(perspective_reversed, 0u),
            sphere_problems(perspective_reversed, 1u),
            sphere_problems(perspective_reversed, 2u),
            sphere_problems(perspective_reversed, 3u),
        );
}

// Each component holds the flags for one placement; see `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective_infinite_reversed() -> vec4u {
    return vec4u(
            sphere_problems(perspective_infinite_reversed, 0u),
            sphere_problems(perspective_infinite_reversed, 1u),
            sphere_problems(perspective_infinite_reversed, 2u),
            sphere_problems(perspective_infinite_reversed, 3u),
        );
}

// Each component holds the flags for one placement; see `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_orthographic() -> vec4u {
    return vec4u(
            sphere_problems(orthographic, 0u),
            sphere_problems(orthographic, 1u),
            sphere_problems(orthographic, 2u),
            sphere_problems(orthographic, 3u),
        );
}

// Each component holds the flags for one placement; see `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_orthographic_reversed() -> vec4u {
    return vec4u(
            sphere_problems(orthographic_reversed, 0u),
            sphere_problems(orthographic_reversed, 1u),
            sphere_problems(orthographic_reversed, 2u),
            sphere_problems(orthographic_reversed, 3u),
        );
}

// Each box test checks one placement. Checking all four in one test returned
// impossible values on an Apple M1 Max; see
// `docs/dev/issues/metal-repeated-loop-calls`.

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

// With near 0.5 and scales (0.75, 1.25), the front face at distance 2 decides
// every edge except the top: x / d is ±0.5, and y / d is -0.5 at the bottom.
// The top is at y = 3, d = 2, so v = 0.5 - 0.625 * 1.5. Depth is 0.5 / 2.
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

// Sets bit `kind` for each projection that gives bounds for a box whose nearest
// face is at `front` and farthest at `back`, in view z.
fn bounded_boxes(back: f32, front: f32) -> u32 {
    var result = 0u;
    for(var kind = 0u; kind < 6u; kind++) {
        let box = Box_3d_f32(vec3f(-0.25, -0.5, back), vec3f(0.5, 0.25, front));
        result |= u32(box_bounds(kind, clip_from_view(kind), box).bounded) << kind;
    }
    return result;
}

// Sets bit `kind` for each projection that gives bounds for a sphere of radius
// 1 whose nearest point is at `front`, in view z.
fn bounded_spheres(front: f32) -> u32 {
    var result = 0u;
    for(var kind = 0u; kind < 6u; kind++) {
        let centre = vec3f(0.25, -0.5, front - 1.0);
        result |= u32(sphere_bounds(kind, clip_from_view(kind), centre, 1.0).bounded) << kind;
    }
    return result;
}

// The boxes stop just beyond the near plane, touch it, cross it, cross the
// camera, and lie wholly behind the camera. Only the first has bounds.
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

// The spheres stop just beyond the near plane, touch it, cross it, cross the
// camera, and lie wholly behind the camera. Only the first has bounds.
// The orthographic margin is about 0.00016 in distance here, so the first sphere
// stops 0.0005 beyond the plane.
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

// A matrix whose depth is 0.25 everywhere, so that only the sign of `w` can
// tell which points are in front of the camera.
fn constant_depth() -> mat4x4f {
    return mat4x4f(
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, -0.25, -1.0),
            vec4f(0.0),
        );
}

// The shapes lie in front of the camera, across it, and behind it.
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

// Without bounds, the other fields describe the whole viewport at the near
// plane. The last component is the depth, standard then reversed.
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

// Empty boxes have an empty rectangle and a depth beyond every real one, even
// when their corners would lie behind the camera.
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

// The clip x of the point (p, p, 0) is `2 * p * p - (2 + 2^-21)` with
// `p = 1 + 2^-23`, which is exactly 2^-45. In `f32`, rounding the products
// loses all or half of it. Clip w is also 2^-45, so the exact UV is (1, 0.5) but
// a direct calculation gives an x of 0.5 or 0.75.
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

// Places local coordinates near (5000, 3000, -7000) a few units in front of a
// camera, so that the translation cancels most of each clip coordinate.
fn far_from_origin(projection: mat4x4f) -> mat4x4f {
    let view_from_local = mat4x4f(
            vec4f(0.8, 0.0, -0.6, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.6, 0.0, 0.8, 0.0),
            vec4f(200.0, -3000.0, 8592.0, 1.0),
        );
    return projection * view_from_local;
}

// Counts the samples, out of 4913, that the bounds contain when they are projected
// as a renderer would, with the same matrix. Bit 31 is set if there are no bounds.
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

// The order is box then sphere with standard depth, then the same with reversed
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

// The view is centred off the camera's axis, as for one eye of a headset, so x and
// y also depend on the distance. The order is box then sphere.
@expects(vec2u(4913u))
fn test_screen_bounds_off_centre_projection() -> vec2u {
    var projection = perspective_matrix_infinite_reversed(1.0, 1.5, 0.1);
    projection[2][0] = 0.375;
    projection[2][1] = -0.25;
    let clip_from_local = far_from_origin(projection);
    return vec2u(contained(clip_from_local, true, false), contained(clip_from_local, true, true));
}

// With near 2^-40, distance 2^30 and radius 2^29, the nearest depth is 2^-69.
// Squaring depths this small underflows, which would lose the radius. The camera
// looks along (0.6, 0, 0.8), so that no single axis holds the whole length. The
// near distance comes from a buffer, so that the compiler can't work out the
// result in advance with more precision or range than the GPU has.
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

// With near 2^-60 and a scale of 2^10, both shapes have a depth of 2^-127 at view
// distance 2^67, which a device may replace with zero. The sphere reaches forward
// to 2^65, where the depth is 2^-125. The box starts at 2^67. Its limit here is
// 2^-126, the smallest value that is safe to compare. The upper limits only check
// that the depths stay tiny.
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

// Returns whether the result has no bounds and the values that go with that.
fn is_unbounded_reversed(bounds: ScreenBounds) -> bool {
    return !bounds.bounded && all(rect_vec4(bounds) == vec4f(0.0, 0.0, 1.0, 1.0))
        && bounds.nearest_depth == 1.0;
}

// Clip x is 2^100. For the sphere, `w` is 1 at the centre and changes by 2^40 per
// unit, so correcting x for that change would overflow. For the box, `w` is 2^-30,
// so x / w itself overflows. The scale of x, 2^50, comes from the buffer. Neither
// shape reaches the near plane.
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

// Bounds far off screen, but well within range, are still computed. Here x / w
// is 2^40, so u is just above 2^39.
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

// The bounds without rounding, for each projection and each `placement`, computed
// in double precision by `misc/tools/references/geom/screen_bounds.py`. Box values
// come from the eight projected corners. Sphere values come from the distance each
// ratio can move from the centre's, `radius * |a - t * b| / w_low`, as in the
// library. Rectangles are low x, low y, high x, high y, and do not depend on the
// depth convention. Depths are for the box, then the sphere.

// The inputs and expected results of one case. A setup step writes them, so the
// compiler can't know them when it compiles the test.
//
// - Rows 0 to 3: the columns of `clip_from_local`.
// - Rows 4 and 5: the box's `low` and `high`.
// - Row 6: the sphere's centre and radius.
// - Rows 7 and 8: the box's and sphere's expected rectangles.
// - Row 9: the box's and sphere's expected depths, then 1 for reversed depth.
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

// Returns whether each side reaches its expected value, and passes it by no more
// than 2^-14. For these cases, the documented margin is at most 5.3e-5.
fn bounds_match(bounds: ScreenBounds, rect: vec4f, depth: f32, reversed: bool) -> bool {
    let depth_excess = select(depth - bounds.nearest_depth, bounds.nearest_depth - depth, reversed);
    let excess = vec4f(rect.xy - bounds.rect.low, bounds.rect.high - rect.zw);
    return bounds.bounded && all(excess >= vec4f(0.0)) && all(excess <= vec4f(0.00006103515625))
        && depth_excess >= 0.0 && depth_excess <= 0.00006103515625;
}

// Checks one case. Bit 0 is set if the box's bounds are right, and bit 1 if the
// sphere's are.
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

// Each lane checks all 24 cases, starting from a different one. Component `i`
// counts the right bounds among the six cases that call site `i` checked: a box
// and a sphere each. Counting right answers makes a run that the GPU abandons,
// which leaves zeros, fail.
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

// These shapes reach from 2^-28 left of the screen centre to 2^-26 right of it,
// both less than half an `f32` step from 0.5. Without the final padding, adding
// 0.5 rounds both edges to exactly 0.5 and cuts off the shape. Each component
// checks that the edges are on either side of 0.5. The comparisons use bits, so
// that the compiler can't cancel the 0.5 from both sides.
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
