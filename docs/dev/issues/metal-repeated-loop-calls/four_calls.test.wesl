// Six tests that each call `box_problems` four times. They expect zeros, and any
// flag above 31 is impossible, but on an Apple M1 Max they often return other
// values. See README.md.
//
// This is the form that the box tests of `geom::screen_bounds` had before they
// were split into one placement each.
import nibe_gpu::geom::box::{Box_3d_f32, box_contains_point_2d_f32, box_empty_2d_f32, box_expand_2d_f32};
import nibe_gpu::geom::screen_bounds::{ScreenBounds, box_screen_bounds, box_screen_bounds_reversed};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec4f};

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

// Problems found when comparing bounds with sampled points.
const not_bounded = 1u;
const point_outside_rect = 2u;
const point_nearer_than_depth = 4u;
const rect_too_large = 8u;
const depth_too_near = 16u;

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
    return problems;
}

@expects(vec4u(0u))
fn test_box_perspective() -> vec4u {
    return vec4u(
        box_problems(perspective, 0u),
        box_problems(perspective, 1u),
        box_problems(perspective, 2u),
        box_problems(perspective, 3u),
    );
}

@expects(vec4u(0u))
fn test_box_perspective_infinite() -> vec4u {
    return vec4u(
        box_problems(perspective_infinite, 0u),
        box_problems(perspective_infinite, 1u),
        box_problems(perspective_infinite, 2u),
        box_problems(perspective_infinite, 3u),
    );
}

@expects(vec4u(0u))
fn test_box_perspective_reversed() -> vec4u {
    return vec4u(
        box_problems(perspective_reversed, 0u),
        box_problems(perspective_reversed, 1u),
        box_problems(perspective_reversed, 2u),
        box_problems(perspective_reversed, 3u),
    );
}

@expects(vec4u(0u))
fn test_box_perspective_infinite_reversed() -> vec4u {
    return vec4u(
        box_problems(perspective_infinite_reversed, 0u),
        box_problems(perspective_infinite_reversed, 1u),
        box_problems(perspective_infinite_reversed, 2u),
        box_problems(perspective_infinite_reversed, 3u),
    );
}

@expects(vec4u(0u))
fn test_box_orthographic() -> vec4u {
    return vec4u(
        box_problems(orthographic, 0u),
        box_problems(orthographic, 1u),
        box_problems(orthographic, 2u),
        box_problems(orthographic, 3u),
    );
}

@expects(vec4u(0u))
fn test_box_orthographic_reversed() -> vec4u {
    return vec4u(
        box_problems(orthographic_reversed, 0u),
        box_problems(orthographic_reversed, 1u),
        box_problems(orthographic_reversed, 2u),
        box_problems(orthographic_reversed, 3u),
    );
}
