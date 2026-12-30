// Generated from src/shaders/draw/stroke.wesl.j2. Do not edit.
//! Draw thick lines that keep a constant width in pixels and build the corners
//! where segments meet.
//!
//! - [`stroke_segment_corner`] projects a 3D segment into a rectangle on
//!   screen. Each vertex shader invocation supplies one corner.
//! - [`stroke_join`] connects two segments of a 2D path with a pointed miter
//!   or a flat bevel.
//!
//! This example draws lines four pixels wide with smooth sides. Use a triangle
//! strip with four vertices and one instance per segment.
//!
//! ```wesl
//! import nibe_gpu::draw::stroke::stroke_segment_corner;
//! import nibe_gpu::sdf::draw::sdf_stroke_coverage;
//!
//! struct Camera {
//!     clip_from_world: mat4x4f,
//!     viewport_size: vec2f,
//! }
//!
//! struct Segment {
//!     start: vec4f,
//!     end: vec4f,
//! }
//!
//! struct Varyings {
//!     @builtin(position) position: vec4f,
//!     @location(0) @interpolate(linear) offset: f32,
//!     @location(1) along: f32,
//! }
//!
//! @group(0) @binding(0) var<uniform> camera: Camera;
//! @group(0) @binding(1) var<storage, read> segments: array<Segment>;
//!
//! const half_width = 2.0;
//! const smoothing = 1.0;
//!
//! @vertex
//! fn vertex(@builtin(vertex_index) corner: u32, @builtin(instance_index) index: u32) -> Varyings {
//!     let a = camera.clip_from_world * vec4f(segments[index].start.xyz, 1.0);
//!     let b = camera.clip_from_world * vec4f(segments[index].end.xyz, 1.0);
//!     let at_end = corner >= 2u;
//!     let side = select(1.0, -1.0, (corner & 1u) == 1u);
//!
//!     // Extend each side by half the fade width.
//!     let padded = half_width + 0.5 * smoothing;
//!     let at = stroke_segment_corner(a, b, at_end, side, padded, camera.viewport_size);
//!     return Varyings(at.position, side * padded, at.t);
//! }
//!
//! @fragment
//! fn fragment(in: Varyings) -> @location(0) vec4f {
//!     let colour = mix(vec3f(1.0, 0.4, 0.1), vec3f(0.1, 0.4, 1.0), in.along);
//!     return vec4f(colour, sdf_stroke_coverage(in.offset, half_width, smoothing));
//! }
//! ```
//!
//! ### Smooth edges
//!
//! To fade each side over `smoothing` pixels, follow these steps.
//!
//! - Add half of `smoothing` to the half width passed to
//!   [`stroke_segment_corner`]. This leaves room for the full fade.
//! - Pass the signed distance from the centreline in pixels to the fragment
//!   shader. Use `@interpolate(linear)` so the distance changes evenly across
//!   the screen. Perspective interpolation would distort it.
//! - Use [`sdf_stroke_coverage`](nibe_gpu::sdf::draw::sdf_stroke_coverage)
//!   with that distance and the original half width to get alpha.
//!
//! Keep the default interpolation for values along the line, such as `along`.
//!
//! On some OpenGL ES and WebGL 2 devices, wgpu rejects `@interpolate(linear)`
//! because the device lacks support. Pass `offset * position.w` with default
//! interpolation and multiply the interpolated value by `position.w` in the
//! fragment shader, where it holds `1 / w`.
//!
//! ### Joins, caps and dashes
//!
//! The rectangle stops at each endpoint with a flat, unsmoothed edge. For
//! round or projecting square caps, build a larger rectangle. Shade it in
//! pixel coordinates using the distance to the whole line from
//! [`sdf_capsule_2d`](nibe_gpu::sdf::primitives::sdf_capsule_2d) or
//! [`sdf_oriented_box`](nibe_gpu::sdf::primitives::sdf_oriented_box). You
//! choose the vertex order, split round joins into triangles and place dashes.
//!
//! To join two segments of a 3D path, find both directions in pixels. Call
//! [`stroke_segment_corner`] with `side` set to `0` at both ends of each
//! segment. Subtract the start value of
//! `position.xy / position.w * viewport_size` from the end value. This works
//! even if the far endpoint lies behind the camera. Pass the directions to
//! [`stroke_join`]. Skip the join if either segment has `valid` set to `false`
//! or the shared vertex lies outside the depth range.
//!
//! ### Left and right
//!
//! With +y up, rotate the direction of travel a quarter turn counter-clockwise
//! to find the left side, as [`perp_2d`](nibe_gpu::math::vector::perp_2d)
//! does. This matches screen left in clip space. Framebuffer coordinates,
//! including `@builtin(position)` in a fragment shader, have +y down. There,
//! screen left for direction `(x, y)` is `(y, -x)`.

import nibe_gpu::math::float::reciprocal::div_or_vec2f;
import nibe_gpu::math::vector::perp_2d;

/// Offsets from the shared vertex to the left side of a join. Each assumes a
/// line with a half width of 1.
public struct StrokeJoin {
    /// Offset to the left edge of the incoming segment. Its length is 1.
    incoming: vec2f,

    /// Offset to the left edge of the outgoing segment. Its length is 1.
    outgoing: vec2f,

    /// Offset to the point where the left edges meet for a miter, or to the
    /// midpoint of `incoming` and `outgoing` for a bevel.
    tip: vec2f,

    /// `true` for a pointed miter and `false` for a flat bevel.
    is_miter: bool,
}

/// Returns the offsets needed to join the left edges of two thick 2D line
/// segments.
///
/// Pass the direction of travel towards the shared vertex as `incoming` and
/// the direction away from it as `outgoing`. Both must be nonzero. Their
/// lengths do not matter. Use the same scale on both axes, as in pixel
/// coordinates, to avoid distorting the join.
///
/// Multiply each offset by the half width and add it to the vertex. Negate the
/// offsets for the right side. With +y down, the returned offsets appear on
/// the right on screen.
///
/// Fill the gap on the outside of the turn. This is the right side when
/// [`cross_2d(incoming, outgoing)`](nibe_gpu::math::vector::cross_2d) is
/// positive and the left when it is negative. Using the positions computed
/// from the offsets, draw triangles (vertex, `incoming`, `tip`) and (vertex,
/// `tip`, `outgoing`). This also works for a bevel because `tip` lies on its
/// flat edge.
///
/// Set `miter_limit` from 1 to 1024. It limits the distance from the vertex to
/// the tip in half widths, just like SVG's `stroke-miterlimit`, which defaults
/// to 4. Sharper turns produce longer miters. Beyond the limit the join
/// becomes a bevel.
///
/// - A straight continuation has length 1.
/// - A right-angle turn has length $`\sqrt{2}`$.
/// - An exact reversal always gives a bevel with `tip` near zero.
///
/// On the inside of a turn, use the miter tip to trim the segments where their
/// inner edges cross. The tip reaches back along each segment by
/// `half_width * abs(dot(tip, direction))`, where `direction` is that
/// segment's unit direction. If this exceeds either segment's length, the
/// edges do not cross and you cannot trim there. A bevel tip never gives this
/// crossing.
///
/// Relative error in a miter's `tip` grows with its length, reaching about
/// 2^-12 at length 1024. Within that error of the limit, either join can
/// result. With a limit of 1, even a straight continuation can give either
/// join, with the same offsets up to rounding.
@must_use public fn stroke_join(incoming: vec2f, outgoing: vec2f, miter_limit: f32) -> StrokeJoin {
    let left_in = perp_2d(normalize(incoming));
    let left_out = perp_2d(normalize(outgoing));

    // For a turn through φ, the unit offsets sum to a vector along the miter
    // of length `2 cos(φ / 2)`. The miter length is `1 / cos(φ / 2)`, or
    // `2 / length(sum)`. Near a reversal, adding offsets retains more
    // precision than computing half the squared length as `1 + dot(u, v)`.
    let sum = left_in + left_out;
    let sum_squared = dot(sum, sum);

    // Compare before dividing, so a reversal never divides by zero.
    if sum_squared * miter_limit * miter_limit < 4.0 {
        return StrokeJoin(left_in, left_out, 0.5 * sum, false);
    }
    return StrokeJoin(left_in, left_out, sum * (2.0 / sum_squared), true);
}

/// A screen rectangle corner returned by [`stroke_segment_corner`].
public struct StrokeCorner {
    /// The corner in clip space, ready for `@builtin(position)`.
    position: vec4f,

    /// Position of the clipped endpoint along the original segment, from `0`
    /// at `a` to `1` at `b`.
    t: f32,

    /// Whether any segment remains to draw. If `false`, `t` is `0` and all
    /// four corners coincide outside the view, so nothing appears.
    valid: bool,
}

// Keep `w` at least 2^-60, the smallest supported input magnitude. This
// preserves every supported positive `w`.
const min_w = 8.673617379884035e-19;

// Treat projected lengths below 2^-22 of the endpoints' distance from the
// screen centre as rounding error.
const min_relative_length = 2.384185791015625e-7;

// Returns the weights of `from` and `to` at entry into the depth range,
// travelling from `from`. Each input gives one endpoint's signed distances to
// both planes, negative outside. Each plane must have at least one endpoint on
// or inside it.
//
// Compute both weights directly. When one endpoint lies far outside,
// subtracting the larger weight from 1 can round the smaller one to zero.
fn clipped_weights(from_inside: vec2f, to_inside: vec2f) -> vec2f {
    let outside = from_inside < vec2f(0.0);
    let span = to_inside - from_inside;
    let keep = select(vec2f(1.0), div_or_vec2f(to_inside, span, vec2f(1.0)), outside);
    let move_by = select(vec2f(0.0), div_or_vec2f(-from_inside, span, vec2f(0.0)), outside);

    // The plane crossed last decides both weights.
    return vec2f(min(keep.x, keep.y), max(move_by.x, move_by.y));
}

/// Returns one corner of a rectangle that draws the segment from `a` to `b` at
/// a constant width in pixels.
///
/// Call once per corner, usually in the vertex shader.
///
/// - Pass the same clip-space endpoints `a` and `b` for all four corners,
///   before dividing by `w`.
/// - Set `at_end` to `false` for the start at `a` or `true` for the end at
///   `b`.
/// - Looking along the segment from `a` to `b` on screen, use `side` of `1`
///   for left, `-1` for right or `0` for the centreline.
/// - `half_width` is the nonnegative distance in pixels from the centreline to
///   either edge.
/// - `viewport_size` gives the viewport width and height in pixels. Each must
///   be at least 1.
///
/// For a triangle strip, use start left, start right, end left, end right.
/// Both triangles then run counter-clockwise on screen.
///
/// The function clips the segment to WebGPU's depth range `0 <= z <= w`.
/// Endpoints may lie behind the camera. Standard and reversed depth both work
/// with or without a far plane. The GPU clips any part of the rectangle that
/// extends beyond the sides of the screen.
///
/// Each corner keeps its centreline point's `z` and `w` for depth testing and
/// perspective interpolation. To interpolate endpoint values, pass
/// `mix(value_a, value_b, corner.t)` from each corner to the fragment shader
/// using the default interpolation.
///
/// When `valid` is `true`, `w` is positive. Without a near plane, for example
/// when `z` is always zero, the visible segment can reach the camera plane at
/// `w = 0`. The function substitutes a tiny positive `w` there. If `x` and `y`
/// are also zero or nearly zero, the line passes through or very near the
/// camera and may point the wrong way.
///
/// Clipping loses accuracy when both endpoints are far away compared with `w`
/// at the cut. For a clipped endpoint on screen, the error in `xy / w` can
/// reach about 2^-22 times the largest absolute endpoint coordinate divided by
/// `w` at the cut. With endpoints 1000 units away and a near plane at 0.1,
/// that can mean about 2 pixels in a viewport 1920 pixels wide.
///
/// This error can also change the direction, so a short projected segment can
/// have larger errors at the corners than on the centreline. Split very long
/// segments to keep one endpoint near the cut and reduce the error.
///
/// The result has `valid` set to `false` in either case below.
///
/// - No part of the segment lies within the depth range.
/// - The visible part projects to a point, for example when it points directly
///   at the camera. Lengths below about 2^-21 times the distance from the
///   screen centre also count as a point. On screen this is under a hundredth
///   of a pixel for viewports up to 16384 pixels wide.
///
/// You can ignore `valid` when drawing all four corners together as a
/// rectangle.
@must_use
public fn stroke_segment_corner(
    a: vec4f,
    b: vec4f,
    at_end: bool,
    side: f32,
    half_width: f32,
    viewport_size: vec2f,
) -> StrokeCorner {
    let hidden = StrokeCorner(vec4f(2.0, 2.0, 0.0, 1.0), 0.0, false);

    // Reject segments wholly outside either plane. Visible points satisfy
    // `w >= z >= 0` and projection requires some positive `w`.
    let a_inside = vec2f(a.z, a.w - a.z);
    let b_inside = vec2f(b.z, b.w - b.z);
    if any(max(a_inside, b_inside) < vec2f(0.0)) || max(a.w, b.w) <= 0.0 {
        return hidden;
    }

    // Across a visible segment, the weight of `a` falls and that of `b` rises.
    // Accept either change because one weight may round to 1 at both ends.
    let start_weights = clipped_weights(a_inside, b_inside);
    let end_weights = clipped_weights(b_inside, a_inside).yx;
    if start_weights.x <= end_weights.x && start_weights.y >= end_weights.y {
        return hidden;
    }

    // At the camera plane, `w` can round to zero or below. A small positive
    // value represents a distant point in the same direction.
    var start = a * start_weights.x + b * start_weights.y;
    var end = a * end_weights.x + b * end_weights.y;
    start.w = max(start.w, min_w);
    end.w = max(end.w, min_w);

    // Multiply `end.xy / end.w - start.xy / start.w` by both positive `w`
    // values to preserve direction without dividing by tiny values.
    let end_term = end.xy * start.w;
    let start_term = start.xy * end.w;
    let along = end_term - start_term;
    let reach = max(abs(along.x), abs(along.y));
    let size = abs(end_term) + abs(start_term);
    if reach <= min_relative_length * max(size.x, size.y) {
        return hidden;
    }

    // Find the perpendicular in pixels, then convert the offset to clip space.
    // Divide by `reach` first to keep the squared length in range.
    let normal = perp_2d(normalize(along / reach * viewport_size));
    let offset = normal * (side * half_width) * 2.0 / viewport_size;

    // Scale by `w` to cancel the division that follows the vertex stage.
    let centre = select(start, end, at_end);
    let t = select(start_weights.y, end_weights.y, at_end);
    return StrokeCorner(vec4f(centre.xy + offset * centre.w, centre.zw), t, true);
}
