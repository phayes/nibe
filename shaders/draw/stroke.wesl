// Generated from src/shaders/draw/stroke.wesl.j2. Do not edit.
//! Build the geometry of thick lines: segments with a constant width in
//! pixels, and the corners where they meet.
//!
//! - [`stroke_segment_corner`] turns a 3D line segment into a rectangle on
//!   screen, one corner per vertex shader invocation.
//! - [`stroke_join`] finds the points that connect two segments of a 2D path,
//!   as a pointed miter or a flat bevel.
//!
//! This example draws each segment as a line four pixels wide with smooth
//! sides. Draw it as a triangle strip with 4 vertices and one instance per
//! segment:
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
//!     // Make room for the soft edges.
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
//! The example fades the sides of the line over `smoothing` pixels. This takes
//! three steps:
//!
//! - Add half of `smoothing` to the half width passed to
//!   [`stroke_segment_corner`], so the rectangle covers the whole fade.
//! - Pass the signed offset from the centreline, in pixels, to the fragment
//!   shader. Mark it `@interpolate(linear)`: it varies evenly across the screen,
//!   and the default perspective interpolation would distort it.
//! - Call [`sdf_stroke_coverage`](nibe_gpu::sdf::draw::sdf_stroke_coverage) with
//!   that offset and the original half width, and use the result as alpha.
//!
//! Values that belong to the line itself, such as `along`, keep the default
//! interpolation.
//!
//! Some OpenGL ES and WebGL 2 devices don't support `@interpolate(linear)`, and
//! wgpu rejects it on them. For those, pass `offset * position.w` with the
//! default interpolation and multiply it by `position.w` in the fragment shader,
//! where that field holds `1 / w`.
//!
//! ### Joins, caps and dashes
//!
//! The rectangle ends squarely at the segment's endpoints, without smoothing
//! there. For round or square ends, build your own larger rectangle around the
//! line and shade it with the distance to the whole line, using
//! [`sdf_capsule_2d`](nibe_gpu::sdf::primitives::sdf_capsule_2d) or
//! [`sdf_oriented_box`](nibe_gpu::sdf::primitives::sdf_oriented_box) in pixel
//! coordinates. The caller also chooses the vertex order, divides round joins
//! into triangles and places dashes.
//!
//! To join the segments of a 3D path, first find each segment's direction in
//! pixels. Call [`stroke_segment_corner`] with a `side` of 0 for both ends, and
//! take the change in `position.xy / position.w * viewport_size` from start to
//! end. This works even when the far end of a segment is behind the camera. Pass
//! the two directions to [`stroke_join`]. Skip the join if either segment is not
//! `valid`, or if the vertex they share is outside the depth range.
//!
//! ### Left and right
//!
//! Left is the side on your left as you travel along the line, when +y points
//! up: a quarter turn counter-clockwise, as
//! [`perp_2d`](nibe_gpu::math::vector::perp_2d) gives. Clip space has +y up, so
//! this is also the left side on screen. Framebuffer coordinates, such as
//! `@builtin(position)` in a fragment shader, have +y down. There, the left side
//! of the direction `(x, y)` is `(y, -x)`.

import nibe_gpu::math::float::reciprocal::div_or_vec2f;
import nibe_gpu::math::vector::perp_2d;

/// The left side of a join between two segments, as offsets from the vertex
/// where they meet. The offsets are for a line of half width 1.
public struct StrokeJoin {
    /// Offset to the left edge of the incoming segment. Its length is 1.
    incoming: vec2f,

    /// Offset to the left edge of the outgoing segment. Its length is 1.
    outgoing: vec2f,

    /// Offset to the tip of the miter, where the two left edges meet. For a
    /// bevel, this is instead the midpoint of `incoming` and `outgoing`.
    tip: vec2f,

    /// Whether the join is a miter. If false, it is a bevel.
    is_miter: bool,
}

/// Returns the offsets that join two segments of a thick 2D line, for the left
/// side of the line.
///
/// `incoming` is the direction of travel into the vertex and `outgoing` the
/// direction out of it. Neither may be zero, and their lengths don't matter. Use
/// coordinates with the same scale on both axes, such as pixels, because a
/// stretched space would skew the join.
///
/// Multiply each offset by the line's half width and add it to the vertex. For
/// the right side, negate the offsets. The gap to fill is on the outside of the
/// turn: the right side when
/// [`cross_2d(incoming, outgoing)`](nibe_gpu::math::vector::cross_2d) is
/// positive, and the left side when it is negative. If +y points down in your
/// coordinates, the offsets returned here are on the right as seen on screen.
///
/// To fill the gap, draw the triangles (vertex, `incoming`, `tip`) and
/// (vertex, `tip`, `outgoing`). These work for a bevel too, because its `tip` lies
/// on the flat edge.
///
/// `miter_limit` is the longest miter allowed, measured from the vertex to the
/// tip in half widths. It must be from 1 to 1024. This is the same ratio as
/// `stroke-miterlimit` in SVG, where the default is 4. A sharper turn has a longer
/// miter, and becomes a bevel once it passes the limit:
///
/// - A straight continuation has a miter of length 1.
/// - A right-angle turn has a miter of length √2.
/// - An exact reversal has no miter. It is always a bevel, with a `tip` of about
///   zero.
///
/// On the inside of the turn, a miter's tip is where the two inner edges cross, so
/// it can be used to trim the segments. It reaches back along each segment by
/// `half_width * abs(dot(tip, direction))`, where `direction` is that segment's
/// direction with length 1. If this is longer than either segment, the edges don't
/// cross and the tip can't be used. A bevel's tip is never this crossing point.
///
/// The relative error of a miter `tip` grows with its length, to about 2^-12 at
/// a length of 1024. A miter whose length is within that error of the limit can
/// become either kind of join. With a limit of 1, a straight continuation can be
/// either, and the offsets are the same up to rounding.
@must_use public fn stroke_join(incoming: vec2f, outgoing: vec2f, miter_limit: f32) -> StrokeJoin {
    let left_in = perp_2d(normalize(incoming));
    let left_out = perp_2d(normalize(outgoing));

    // For a turn by angle φ, the sum of the unit offsets points along the miter
    // and has length `2 cos(φ / 2)`. The miter's length is `1 / cos(φ / 2)`, which
    // is `2 / length(sum)`. Adding the offsets keeps more precision near a
    // reversal than `1 + dot(u, v)`, which is half the sum's squared length.
    let sum = left_in + left_out;
    let sum_squared = dot(sum, sum);

    // Compare before dividing, so a reversal never divides by zero.
    if sum_squared * miter_limit * miter_limit < 4.0 {
        return StrokeJoin(left_in, left_out, 0.5 * sum, false);
    }
    return StrokeJoin(left_in, left_out, sum * (2.0 / sum_squared), true);
}

/// One corner of the rectangle that [`stroke_segment_corner`] builds.
public struct StrokeCorner {
    /// The corner in clip space, ready for `@builtin(position)`.
    position: vec4f,

    /// Where this end of the visible part lies on the original segment, from 0
    /// at `a` to 1 at `b`.
    t: f32,

    /// Whether the segment has a visible part to draw. If false, `t` is 0 and all
    /// four corners share one position outside the view, so nothing is drawn.
    valid: bool,
}

// Smallest `w` of a returned position: 2^-60, the smallest input magnitude the
// library supports. No supported positive `w` is changed by it.
const min_w = 8.673617379884035e-19;

// Projected lengths below this fraction of the endpoints' distance from the
// screen's centre are lost in rounding: 2^-22.
const min_relative_length = 2.384185791015625e-7;

// Returns the weights of `from` and `to`, in that order, at the point where the
// segment between them first enters the clip planes, going from `from`. The
// arguments are the ends' signed distances to the planes, negative when outside.
// At least one end must be inside each plane.
//
// The two weights are computed separately because `1 - weight` would lose the
// smaller one to rounding when an endpoint is far outside.
fn clipped_weights(from_inside: vec2f, to_inside: vec2f) -> vec2f {
    let outside = from_inside < vec2f(0.0);
    let span = to_inside - from_inside;
    let keep = select(vec2f(1.0), div_or_vec2f(to_inside, span, vec2f(1.0)), outside);
    let move_by = select(vec2f(0.0), div_or_vec2f(-from_inside, span, vec2f(0.0)), outside);

    // The plane crossed last decides both weights.
    return vec2f(min(keep.x, keep.y), max(move_by.x, move_by.y));
}

/// Returns one corner of the rectangle that draws the segment from `a` to `b` with
/// a constant width in pixels.
///
/// Call it once for each of the four corners, usually in a vertex shader:
///
/// - `a` and `b` are the segment's endpoints in clip space, before dividing by
///   `w`. Pass the same values for all four corners.
/// - `at_end` selects the end of the segment: false for `a`, true for `b`.
/// - `side` is 1 for the left edge and -1 for the right edge, as seen on screen
///   when travelling from `a` to `b`. Zero gives the centreline.
/// - `half_width` is the distance in pixels from the centreline to each edge. It
///   must be nonnegative.
/// - `viewport_size` is the viewport's width and height in pixels. Both must be at
///   least 1.
///
/// For a triangle strip, the order start left, start right, end left, end right
/// makes both triangles counter-clockwise on screen.
///
/// The segment is first cut to WebGPU's depth range, `0 <= z <= w`. Endpoints can
/// therefore lie behind the camera, and both standard and reversed depth work,
/// with or without a far plane. The rectangle can extend past the sides of the
/// screen, where the GPU clips it as usual.
///
/// Each corner keeps the `z` and `w` of its point on the segment, so depth testing
/// and perspective interpolation work as they do for the line itself. To
/// interpolate a value given at the endpoints, compute
/// `mix(value_a, value_b, corner.t)` for each corner and pass it to the fragment
/// shader with the default interpolation.
///
/// `w` is always positive when `valid` is true. Without a near plane, as when `z` is
/// always zero, the visible part can reach the camera's own plane, where `w` is
/// zero. A tiny positive `w` then takes its place. If `x` and `y` are also zero or
/// nearly zero there, the segment passes through the camera itself, and the line
/// can be drawn in the wrong direction.
///
/// An end that was cut loses accuracy when both endpoints are far away compared
/// with the `w` at the cut. For a cut end on screen, the error in `xy / w` can
/// reach about 2^-22 times the endpoints' largest coordinate, divided by that `w`.
/// For example, with endpoints 1000 units away and a near plane at 0.1, this is up
/// to about 2 pixels in a viewport 1920 pixels wide. The error is much smaller when
/// one endpoint is close to the cut. Splitting very long segments avoids it.
///
/// This error also turns the line's direction. When the visible part is short on
/// screen, the corners can therefore be off by more than the centreline is.
///
/// `valid` is false in either of these cases:
///
/// - No part of the segment lies within the depth range.
/// - The visible part projects to a single point, as when it points straight at
///   the camera. A visible part also counts as a point if it is shorter than about
///   2^-21 times its distance from the centre of the screen. For a point on screen,
///   that is under a hundredth of a pixel in a viewport up to 16384 pixels wide.
///
/// The caller can ignore `valid` when drawing all four corners as one rectangle.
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

    // Reject a segment that is wholly outside one plane. A visible point has
    // `w >= z >= 0`, so also reject segments that never have a positive `w`.
    let a_inside = vec2f(a.z, a.w - a.z);
    let b_inside = vec2f(b.z, b.w - b.z);
    if any(max(a_inside, b_inside) < vec2f(0.0)) || max(a.w, b.w) <= 0.0 {
        return hidden;
    }

    // Find the weights of `a` and `b` at each end of the visible part. From start to
    // end, the weight of `a` must fall and the weight of `b` must rise. Near an
    // endpoint, one of them can round to 1 at both ends, so either change will do.
    let start_weights = clipped_weights(a_inside, b_inside);
    let end_weights = clipped_weights(b_inside, a_inside).yx;
    if start_weights.x <= end_weights.x && start_weights.y >= end_weights.y {
        return hidden;
    }

    // A crossing at the camera's plane can round to a `w` of zero or below. A tiny
    // positive `w` stands for a point very far away in the same direction.
    var start = a * start_weights.x + b * start_weights.y;
    var end = a * end_weights.x + b * end_weights.y;
    start.w = max(start.w, min_w);
    end.w = max(end.w, min_w);

    // The projected segment is `end.xy / end.w - start.xy / start.w`. Multiplying
    // by both `w` keeps its direction and avoids dividing by a tiny `w`.
    let end_term = end.xy * start.w;
    let start_term = start.xy * end.w;
    let along = end_term - start_term;
    let reach = max(abs(along.x), abs(along.y));
    let size = abs(end_term) + abs(start_term);
    if reach <= min_relative_length * max(size.x, size.y) {
        return hidden;
    }

    // Turn the direction in pixels, then convert the offset back to clip space.
    // Dividing by `reach` first keeps the squared length in range.
    let normal = perp_2d(normalize(along / reach * viewport_size));
    let offset = normal * (side * half_width) * 2.0 / viewport_size;

    // Scale by `w` to cancel the division that follows the vertex stage.
    let centre = select(start, end, at_end);
    let t = select(start_weights.y, end_weights.y, at_end);
    return StrokeCorner(vec4f(centre.xy + offset * centre.w, centre.zw), t, true);
}
