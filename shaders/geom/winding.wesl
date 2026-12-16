// Generated from src/shaders/geom/winding.wesl.j2. Do not edit.
//! Generalized winding numbers for oriented polylines and triangle soups.
//!
//! Start with `Winding()` and add one [`segment_winding`] per directed edge
//! or one [`triangle_winding`] per oriented face. For a closed path, repeat
//! the first vertex at the end of the `count` vertices in this example.
//!
//! ```wesl
//! var total = Winding();
//! for (var i = 1u; i < count; i++) {
//!     total = winding_add(total, segment_winding(vertices[i - 1u], vertices[i], p));
//! }
//! let side = winding_classify(total, 0.001);
//! ```
//!
//! A simple counterclockwise loop or outward-facing closed shell gives
//! approximately +1 inside and 0 outside. Reversing every primitive negates
//! the sum. Overlapping layers add and opposite orientations cancel.
//! Open shapes can give fractional values even far from a boundary.
//!
//! These are `f32` estimates. For well-conditioned angles allow about 4e-5
//! turns per primitive for `atan` rounding. Nearly opposite rays, thin faces
//! and points near the surface can have much larger errors. The ambiguity
//! tests below can themselves change with rounding. Use a separate distance
//! test for a world-space boundary tolerance.

import nibe_gpu::math::consts::tau;
import nibe_gpu::math::vector::{angle_between_vec2f, cross_2d};

/// A signed winding contribution or sum. The zero value represents an empty shape.
/// Use this value locally. For storage buffers, store the `f32` value and
/// encode the `bool` flag separately as a `u32`.
public struct Winding {
    /// Signed number of turns, excluding ambiguous contributions.
    value: f32,
    /// True if any contribution was ambiguous. The sum is then incomplete.
    ambiguous: bool,
}

/// Returns the sum of two contributions or partial sums at the same point.
/// Propagates ambiguity from either input. Keep partial sums finite.
/// Prefer a balanced reduction for long lists to limit rounding loss.
/// Cancellation can still leave a large relative error near zero.
@must_use public fn winding_add(a: Winding, b: Winding) -> Winding {
    return Winding(a.value + b.value, a.ambiguous || b.ambiguous);
}

/// Returns 1 for inside, -1 for outside or 0 for uncertain.
/// An ambiguous sum or a magnitude within `margin` of 0.5 inclusive is
/// uncertain. Larger magnitudes count as inside regardless of orientation.
/// Pass a nonnegative `margin` in turns to allow for accumulated error.
/// This threshold is a heuristic for open or inconsistently oriented shapes.
@must_use public fn winding_classify(total: Winding, margin: f32) -> i32 {
    let delta = abs(total.value) - 0.5;
    if total.ambiguous || abs(delta) <= margin {
        return 0;
    }
    return select(-1, 1, delta > 0.0);
}

// Both the planar angle and half the solid angle are arguments of (x, y).
fn turns(x: f32, y: f32) -> Winding {
    if x <= 0.000004 && abs(y) <= 0.000004 {
        return Winding(0.0, true);
    }
    let angle = angle_between_vec2f(vec2f(1, 0), vec2f(x, y));
    return Winding(sign(y) * (angle / tau), false);
}

/// Returns the signed angle from `a - p` to `b - p` divided by 2π.
/// Counterclockwise is positive. A zero-length edge contributes zero
/// even at its endpoint.
///
/// Either endpoint or nearly opposite rays give an ambiguous zero.
/// For unit rays the test requires cosine at most 4e-6 and absolute
/// sine at most 4e-6. Collinear points beyond the edge contribute zero
/// up to rounding.
@must_use public fn segment_winding(a: vec2f, b: vec2f, p: vec2f) -> Winding {
    if all(a == b) {
        return Winding();
    }
    if all(p == a) || all(p == b) {
        return Winding(0.0, true);
    }
    let u = normalize(a - p);
    let v = normalize(b - p);
    // For a short edge the two rays can round to the same direction.
    // Subtract the endpoints before scaling so the edge survives.
    let edge = b - a;
    let db = length(b - p);
    if length(edge) <= db {
        return turns(dot(u, v), cross_2d(u, edge / db));
    }
    return turns(dot(u, v), cross_2d(u, v));
}

/// Returns the signed solid angle of `(a, b, c)` at `p` divided by 4π.
/// The contribution is positive on the side opposite the right-hand
/// normal `cross(b - a, c - a)`.
///
/// Collapsed and nearly collinear faces contribute zero even at a vertex
/// when twice the area divided by the squared longest edge is at most 1e-6.
/// Skipping thin faces can leave holes in a closed shell and change the
/// classification without setting `ambiguous`.
///
/// Otherwise vertices and points on or very near the face (including its
/// edges) give an ambiguous zero. For unit rays `u`, `v`, `w` from `p` to
/// the vertices, this includes absolute triple products at most 4e-6
/// when `1 + dot(u, v) + dot(v, w) + dot(w, u)` is at most 4e-6.
/// Coplanar points outside this region contribute zero up to rounding.
@must_use public fn triangle_winding(a: vec3f, b: vec3f, c: vec3f, p: vec3f) -> Winding {
    let ab = b - a;
    let ac = c - a;
    let longest = max(length(ab), max(length(ac), length(c - b)));
    if longest == 0.0 {
        return Winding();
    }
    let normal = cross(ab / longest, ac / longest);
    if dot(normal, normal) <= 1e-12 {
        return Winding();
    }
    if all(p == a) || all(p == b) || all(p == c) {
        return Winding(0.0, true);
    }

    let u = normalize(a - p);
    let v = normalize(b - p);
    let w = normalize(c - p);
    // For distant faces use the original edges to retain small differences
    // between rays. Both scale factors are bounded by one in this branch.
    let db = length(b - p);
    let dc = length(c - p);
    var det = dot(u, cross(v, w));
    if min(db, dc) >= longest {
        det = dot(u, normal) * (longest / db) * (longest / dc);
    }
    // For unit rays (u + v) dot (u + w) gives the denominator.
    // Pair the most opposed rays in a sum to limit cancellation near an edge.
    if dot(v, w) < min(dot(u, v), dot(u, w)) {
        return turns(dot(v + w, v + u), det);
    }
    return turns(dot(u + v, u + w), det);
}
