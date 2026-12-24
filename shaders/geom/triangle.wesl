// Generated from src/shaders/geom/triangle.wesl.j2. Do not edit.
//! [Centroid](https://en.wikipedia.org/wiki/Centroid), area, [normal](https://en.wikipedia.org/wiki/Normal_%28geometry%29), and corner angles of a triangle given by its three
//! corners. Also finds where a [ray](https://en.wikipedia.org/wiki/Ray_casting) or a line segment hits the triangle and which point on it is nearest to a query point.
//!
//! [`triangle_segment_intersection`] is the segment version of the ray test.
//! For several triangles, prepare the segment once.
//!
//! ```wesl
//! let segment = prepare_triangle_segment(p0, p1);
//! let first = triangle_segment_intersection_prepared(a, b, c, segment);
//! let second = triangle_segment_intersection_prepared(a, c, d, segment);
//! ```
//!
//! [`triangle_segment_crossing_grid`] decides exactly, on integer grid
//! coordinates, whether a segment crosses a triangle, only touches it, or
//! misses it, so triangles that share an edge or corner always agree.
//! Use [`triangle_segment_crossing_perturbed_grid`] to count crossings
//! through a tessellated surface.
//!
//! [`triangle_ray_intersection`] finds ray hits; [`triangle_closest_point`]
//! finds nearest points. For a hit or nearest point, they return [barycentric coordinates](https://en.wikipedia.org/wiki/Barycentric_coordinate_system):
//! weights `(wa, wb, wc)` for corners `a`, `b`, and `c`. The weights sum to 1
//! up to rounding and describe the point `wa * a + wb * b + wc * c`.
//! Use
//! [`barycentric_interpolate`](nibe_gpu::geom::barycentric::barycentric_interpolate)
//! from `nibe_gpu::geom::barycentric` to blend corner values, such as normals
//! or texture coordinates, at that point:
//!
//! ```wesl
//! import nibe_gpu::geom::triangle::triangle_ray_intersection;
//! import nibe_gpu::geom::barycentric::barycentric_interpolate_vec3f;
//!
//! // Blends the corner normals at a hit with t in [0, 100], then normalizes
//! // the result. The blended normal must be nonzero. Returns zero on a miss.
//! fn shading_normal(a: vec3f, b: vec3f, c: vec3f, normals: array<vec3f, 3>, origin: vec3f, direction: vec3f) -> vec3f {
//!     let hit = triangle_ray_intersection(a, b, c, origin, direction, 0.0, 100.0);
//!     if (!hit.hit) {
//!         return vec3f(0.0);
//!     }
//!     return normalize(barycentric_interpolate_vec3f(hit.weights, normals[0], normals[1], normals[2]));
//! }
//! ```
//!
//! [`triangle_ray_t_error`] bounds the rounding error in a hit's `t`. Use it to
//! place a new ray's origin safely on one side of the surface.
//!
//! Sum [`triangle_area_vector`] over the faces around a vertex for
//! an area-weighted vertex normal. Sum [`triangle_signed_area`] over a fan of
//! triangles for the signed [area of a polygon](https://en.wikipedia.org/wiki/Shoelace_formula). [`triangle_corner_cotangent`] gives
//! the weights of the [cotangent Laplacian](https://en.wikipedia.org/wiki/Discrete_Laplace_operator#Mesh_Laplacians) without trigonometric functions.
//!
//! Corner order sets the orientation: the area vector and the normal point toward
//! the side from which `a`, `b`, `c` appear counter-clockwise.
//!
//! For corners with small integer coordinates the area vector is exact, so
//! [collinear](https://en.wikipedia.org/wiki/Collinearity) or coincident corners give exactly zero. For nearly collinear
//! corners, rounding can make the computed area vector zero or point the wrong
//! way.

import nibe_gpu::math::vector::{
    angle_between_vec2f,
    angle_between_vec3f,
    cross_2d,
    normalize_or_zero_vec3f
};
import nibe_gpu::math::float::reciprocal::div_or_f32;
import nibe_gpu::math::consts::sqrt_3;
import nibe_gpu::math::integer::wide::{mul_wide_i32, sign_i64, sub_i64};
import nibe_gpu::geom::segment::{
    segment_closest_parameter_2d,
    segment_closest_parameter_3d,
    segments_intersect_grid
};
import nibe_gpu::geom::predicates::{orient2d_grid, orient3d_grid};

// Provenance: original Nibe implementations written from memory of published
// algorithms. The ray test follows Woop, Benthin and Wald, "Watertight
// Ray/Triangle Intersection", JCGT 2013. The paper requires that reversing
// an edge's endpoints exactly negate its test result, so rays cannot slip
// between triangles sharing that edge. A fixed endpoint order preserves this
// property here, even when the compiler fuses multiplication and addition.
// The closest-point test follows the corner, edge and interior regions in
// Ericson, Real-Time Collision Detection, section 5.1.5.
// The exact segment crossing test uses the standard sign tests: the plane
// side of each endpoint, then the orientation of the segment against each
// edge, both from `orient3d`.

// The smallest normal `f32`, 2^-126. Doubled areas and squared normals below
// it count as zero.
const min_normal = 1.1754943508222875e-38;

/// Returns the mean of the corners `a`, `b`, and `c`.
///
/// Requires components no larger than 2^127 in magnitude. The
/// result stays finite even when the sum of the corners would overflow.
///
/// Each component's error is at most a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the largest matching corner component.
///
/// Known issue: on Metal through wgpu, fast math may combine the three divisions
/// into a single division of the sum. Corners whose sum exceeds the `f32` range
/// can then give an infinite result. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family triangle_centroid
/// @variant dim=2d
@must_use public fn triangle_centroid_2d(a: vec2f, b: vec2f, c: vec2f) -> vec2f {
    // Divide before adding so the sum cannot overflow.
    return a / 3.0 + b / 3.0 + c / 3.0;
}

/// Returns the mean of the corners `a`, `b`, and `c`.
///
/// Requires components no larger than 2^127 in magnitude. The
/// result stays finite even when the sum of the corners would overflow.
///
/// Each component's error is at most a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the largest matching corner component.
///
/// Known issue: on Metal through wgpu, fast math may combine the three divisions
/// into a single division of the sum. Corners whose sum exceeds the `f32` range
/// can then give an infinite result. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family triangle_centroid
/// @variant dim=3d
@must_use public fn triangle_centroid_3d(a: vec3f, b: vec3f, c: vec3f) -> vec3f {
    // Divide before adding so the sum cannot overflow.
    return a / 3.0 + b / 3.0 + c / 3.0;
}

/// Returns the area vector `cross(b - a, c - a)`: perpendicular to the triangle,
/// with length twice its area. A zero-area triangle gives the zero vector.
@must_use public fn triangle_area_vector(a: vec3f, b: vec3f, c: vec3f) -> vec3f {
    return cross(b - a, c - a);
}

/// Returns the triangle's unit normal, or the zero vector when the triangle is too
/// small to normalize reliably.
///
/// Returns the zero vector, never NaN, when the computed squared length of the
/// area vector is below 2^-102: roughly, when twice the area is below
/// 2^-51. This covers zero-area triangles. A nonzero result has length
/// within a few ULP of 1.
///
/// Requires a computed area vector whose length is below about 1.8e19. Large,
/// nearly cancelling edge products can push it there even when the triangle's
/// true area is small or zero.
@must_use public fn triangle_normal(a: vec3f, b: vec3f, c: vec3f) -> vec3f {
    return normalize_or_zero_vec3f(triangle_area_vector(a, b, c));
}

/// Returns the triangle's area, which is never negative and does not depend on
/// the corner order. A zero-area triangle gives zero.
///
/// Requires a computed area vector whose length is below about 1.8e19. Large,
/// nearly cancelling edge products can push it there even when the triangle's
/// true area is small or zero.
///
/// The result is within a few ULP of half the computed area vector's length when
/// twice the area is at least 2^-51. Smaller areas lose accuracy
/// as squares underflow, and may compute as zero.
///
/// @family triangle_area
/// @variant dim=3d
@must_use public fn triangle_area_3d(a: vec3f, b: vec3f, c: vec3f) -> f32 {
    return 0.5 * length(triangle_area_vector(a, b, c));
}

/// Returns the interior angle at `corner` of the triangle with corners `corner`,
/// `p`, and `q`, in radians from 0 to π.
///
/// Stays accurate even for angles close to 0 or π. Returns 0 when
/// `p` or `q` is the same point as `corner`.
///
/// The error is at most about 2.5e-4 radians.
///
/// The stated accuracy requires the product of the two edge lengths to be at
/// least 2^-100.
/// For smaller products, underflow can increase the error.
///
/// @family triangle_corner_angle
/// @variant dim=2d
@must_use public fn triangle_corner_angle_2d(corner: vec2f, p: vec2f, q: vec2f) -> f32 {
    return angle_between_vec2f(p - corner, q - corner);
}

/// Returns the cotangent of the interior angle at `corner` of the triangle with
/// corners `corner`, `p`, and `q`. The cotangent is cosine divided by sine;
/// it is often used as a weight when smoothing triangle meshes.
///
/// The result is positive for an angle below π/2, zero for a right angle,
/// and negative for an angle above π/2.
///
/// Returns 0 for a corner treated as degenerate (an angle of 0 or π), when the
/// magnitude of the cross product of the edge vectors computes below 2^-126.
/// This covers corners on a straight line or at the same point; a weight of 0
/// makes no contribution to a mesh Laplacian. Angles very close to 0 or π
/// can give large results. Rounding can also make a degenerate corner return
/// a large result.
///
/// Requires a result below about 3.4e38 in magnitude. Angles very close to
/// 0 or π can exceed this limit.
///
/// For an angle θ with sin(θ) ≥ 2^-20, the absolute error is a few multiples of
/// 2^-24 / sin²(θ), plus 2.5 ULP (units in the last place). Closer to 0
/// or π, rounding of the cross product dominates; no error bound is promised.
///
/// The stated accuracy requires the product of the two edge lengths to be at
/// least 2^-100.
/// For smaller products, underflow can increase the error.
///
/// @family triangle_corner_cotangent
/// @variant dim=2d
@must_use public fn triangle_corner_cotangent_2d(corner: vec2f, p: vec2f, q: vec2f) -> f32 {
    let u = p - corner;
    let v = q - corner;
    return div_or_f32(dot(u, v), abs(cross_2d(u, v)), 0.0);
}

/// Returns the interior angle at `corner` of the triangle with corners `corner`,
/// `p`, and `q`, in radians from 0 to π.
///
/// Stays accurate even for angles close to 0 or π. Returns 0 when
/// `p` or `q` is the same point as `corner`.
///
/// Each component of the edges `p - corner` and `q - corner` must be no
/// larger than 2^31 in magnitude.
///
/// The error is at most about 2.5e-4 radians.
///
/// The stated accuracy requires the product of the two edge lengths to be at
/// least 2^-38.
/// For smaller products, underflow can increase the error.
///
/// @family triangle_corner_angle
/// @variant dim=3d
@must_use public fn triangle_corner_angle_3d(corner: vec3f, p: vec3f, q: vec3f) -> f32 {
    return angle_between_vec3f(p - corner, q - corner);
}

/// Returns the cotangent of the interior angle at `corner` of the triangle with
/// corners `corner`, `p`, and `q`. The cotangent is cosine divided by sine;
/// it is often used as a weight when smoothing triangle meshes.
///
/// The result is positive for an angle below π/2, zero for a right angle,
/// and negative for an angle above π/2.
///
/// Returns 0 for a corner treated as degenerate (an angle of 0 or π), when the
/// length of the cross product of the edge vectors computes below 2^-126.
/// This covers corners on a straight line or at the same point; a weight of 0
/// makes no contribution to a mesh Laplacian. Angles very close to 0 or π
/// can give large results. Rounding can also make a degenerate corner return
/// a large result.
///
/// Each component of the edges `p - corner` and `q - corner` must be no
/// larger than 2^31 in magnitude.
///
/// Requires a result below about 3.4e38 in magnitude. Angles very close to
/// 0 or π can exceed this limit.
///
/// For an angle θ with sin(θ) ≥ 2^-20, the absolute error is a few multiples of
/// 2^-24 / sin²(θ), plus 2.5 ULP (units in the last place). Closer to 0
/// or π, rounding of the cross product dominates; no error bound is promised.
///
/// The stated accuracy requires the product of the two edge lengths to be at
/// least 2^-38.
/// For smaller products, underflow can increase the error.
///
/// @family triangle_corner_cotangent
/// @variant dim=3d
@must_use public fn triangle_corner_cotangent_3d(corner: vec3f, p: vec3f, q: vec3f) -> f32 {
    let u = p - corner;
    let v = q - corner;
    return div_or_f32(dot(u, v), length(cross(u, v)), 0.0);
}

/// Returns the signed area of the 2D triangle `a`, `b`, `c`: positive when the
/// corners are counter-clockwise, negative when they are clockwise, and zero
/// when they are collinear or coincide.
///
/// To get the signed area of a simple polygon with corners `v[0]` to
/// `v[n - 1]`, sum `triangle_signed_area(v[0], v[i], v[i + 1])` for `i`
/// from 1 to `n - 2`. The polygon need not be convex.
///
/// For nearly collinear corners, rounding can give the wrong sign or zero; use
/// [`orient2d_grid`](nibe_gpu::geom::predicates::orient2d_grid) from
/// `nibe_gpu::geom::predicates` when the sign must be exact.
@must_use public fn triangle_signed_area(a: vec2f, b: vec2f, c: vec2f) -> f32 {
    let ab = b - a;
    let ac = c - a;
    return 0.5 * cross_2d(ab, ac);
}

/// Returns the nonnegative area of the triangle with corners `a`, `b`, and
/// `c`, regardless of their order. Corners on a straight line or at the same
/// point give zero.
///
/// The area is exact for small integer coordinates. When the corners are
/// nearly on a straight line, rounding can give zero or a small nonzero area.
///
/// @family triangle_area
/// @variant dim=2d
@must_use public fn triangle_area_2d(a: vec2f, b: vec2f, c: vec2f) -> f32 {
    return abs(triangle_signed_area(a, b, c));
}

/// Returns the triangle's quality, `4 * sqrt(3) * area / (sum of squared edge
/// lengths)`: 1 for an equilateral triangle, smaller for less regular shapes,
/// and 0 for collinear corners.
///
/// The result is never negative or above 1, and doesn't depend on the corner
/// order up to rounding.
///
/// Returns 0 when the computed doubled area is below 2^-126 in magnitude. This
/// covers collinear and coincident corners, and also very small or nearly
/// collinear triangles whose doubled area underflows.
///
/// @family triangle_quality
/// @variant dim=2d
@must_use public fn triangle_quality_2d(a: vec2f, b: vec2f, c: vec2f) -> f32 {
    let ab = b - a;
    let bc = c - b;
    let ca = a - c;
    // Degenerate or underflowing triangles first.

    let doubled_area = abs(cross_2d(ab, bc));
    if doubled_area < min_normal {
        return 0.0;
    }

    // 4 * sqrt(3) * area is 2 * sqrt(3) times the doubled area. The sum of
    // squared edges is at least that large, so it is normal here.
    let squared_edges = dot(ab, ab) + dot(bc, bc) + dot(ca, ca);
    return min(2.0 * sqrt_3 * doubled_area / squared_edges, 1.0);
}

/// Returns the triangle's quality, `4 * sqrt(3) * area / (sum of squared edge
/// lengths)`: 1 for an equilateral triangle, smaller for less regular shapes,
/// and 0 for collinear corners.
///
/// The result is never negative or above 1, and doesn't depend on the corner
/// order up to rounding.
///
/// Returns 0 when the computed squared length of `cross(b - a, c - b)`, the
/// squared doubled area, is below 2^-126. This covers collinear and coincident
/// corners, and also very small or nearly collinear triangles whose squared
/// doubled area underflows.
///
/// Requires each nonzero coordinate difference between the corners to be from
/// 2^-31 to 2^30 in magnitude, so products of four
/// differences stay normal and their sums stay finite.
///
/// @family triangle_quality
/// @variant dim=3d
@must_use public fn triangle_quality_3d(a: vec3f, b: vec3f, c: vec3f) -> f32 {
    let ab = b - a;
    let bc = c - b;
    let ca = a - c;
    // Degenerate or underflowing triangles first.

    let normal = cross(ab, bc);
    let normal_squared = dot(normal, normal);
    if normal_squared < min_normal {
        return 0.0;
    }
    let doubled_area = sqrt(normal_squared);

    // 4 * sqrt(3) * area is 2 * sqrt(3) times the doubled area. The sum of
    // squared edges is at least that large, so it is normal here.
    let squared_edges = dot(ab, ab) + dot(bc, bc) + dot(ca, ca);
    return min(2.0 * sqrt_3 * doubled_area / squared_edges, 1.0);
}

/// A segment for repeated [triangle tests](triangle_segment_intersection_prepared).
/// Construct it with [`prepare_triangle_segment`] and pass it unchanged.
public struct PreparedTriangleSegment {
    /// Starting point.
    origin: vec3f,

    /// Coordinate indices in local x, y, z order, with the dominant axis last.
    axes: vec3u,

    /// Local x and y displacement per unit of local z.
    shear: vec2f,

    /// Signed displacement along local z. Zero marks a zero-length segment.
    along: f32,
}

// Chooses a view along the nonzero `direction`, using its largest-magnitude
// component as local z. For a negative component, swapping x and y keeps the
// projected area's sign consistent with the triangle's front and back faces.
fn ray_shear(origin: vec3f, direction: vec3f) -> PreparedTriangleSegment {
    let size = abs(direction);
    var kz = 2u;
    if size.x >= size.y && size.x >= size.z {
        kz = 0u;
    } else if size.y >= size.z {
        kz = 1u;
    }
    var kx = (kz + 1u) % 3u;
    var ky = (kx + 1u) % 3u;
    if direction[kz] < 0.0 {
        let swap = kx;
        kx = ky;
        ky = swap;
    }
    let along = direction[kz];
    return PreparedTriangleSegment(
            origin,
            vec3u(kx, ky, kz),
            vec2f(direction[kx], direction[ky]) / along,
            along,
        );
}

// Moves a corner into coordinates where the ray starts at zero and follows
// local z. Applying the same transform to shared corners gives identical
// coordinates for neighbouring triangles tested against the same ray.
fn sheared_corner(corner: vec3f, ray: PreparedTriangleSegment) -> vec3f {
    let offset = corner - ray.origin;
    let z = offset[ray.axes.z];
    return vec3f(offset[ray.axes.x] - ray.shear.x * z, offset[ray.axes.y] - ray.shear.y * z, z);
}

// Returns `q.x * p.y - q.y * p.x`; its sign tells which side of the
// projected edge contains the ray. Sorting endpoints makes a reversed edge
// use the same arithmetic and then the opposite sign, even if the compiler
// combines multiplication and subtraction into one operation.
fn edge_function(p: vec2f, q: vec2f) -> f32 {
    let swapped = p.x > q.x || (p.x == q.x && p.y > q.y);
    let low = select(p, q, swapped);
    let high = select(q, p, swapped);
    let area = high.x * low.y - high.y * low.x;
    return select(area, -area, swapped);
}

/// The hit or miss result from [`triangle_ray_intersection`], including
/// the hit location and which face was hit.
public struct TriangleRayHit {
    /// Whether the ray hit the triangle between `t_min` and `t_max`, inclusive.
    hit: bool,

    /// Ray parameter at the hit: `origin + t * direction` locates the point.
    /// This is a distance only when `direction` has unit length. Zero on a miss.
    t: f32,

    /// Corner weights in `(a, b, c)` order. On a hit, each lies in `[0, 1]`
    /// and they sum to 1 up to rounding. All three are zero on a miss.
    weights: vec3f,

    /// Whether the ray hit the front face: the side from which `a`, `b`, `c`
    /// appear counter-clockwise. A front hit has
    /// `dot(direction, cross(b - a, c - a)) < 0`. False on a miss.
    front: bool,
}

/// Finds where a ray meets triangle `a`, `b`, `c`. A hit must lie at
/// `origin + t * direction` with `t_min <= t <= t_max`.
///
/// `direction` must be nonzero but need not have unit length. The parameter
/// `t` measures multiples of `direction`; it is a distance only for a unit
/// direction. Negative `t` values describe points behind `origin`.
///
/// - On a hit, `hit` is `true`; `t` and `weights` locate the intersection.
///   Both faces can be hit. Use `front` to distinguish them or reject back faces.
/// - On a miss, `hit` and `front` are `false`, and `t` and all weights are zero.
///   Intersections outside the range miss. If `t_min > t_max`, every ray misses.
///
/// For the hit point,
/// [`barycentric_interpolate_vec3f(weights, a, b, c)`](nibe_gpu::geom::barycentric::barycentric_interpolate_vec3f)
/// from `nibe_gpu::geom::barycentric` is more accurate than `origin + t * direction`.
///
/// The test is watertight, meaning rounding leaves no gaps between triangles that
/// share an edge with identical corner values, in either order. A ray through
/// that edge hits at least one triangle. The same applies to a corner surrounded
/// by a fan of triangles. A ray exactly on an edge or corner can hit every
/// triangle sharing it. This guarantee requires testing the same ray, with the
/// same arguments, against each triangle in the same shader. It does not cover
/// the triangles that always miss, described next.
///
/// These triangles always miss:
///
/// - **Coincident corners**: two or more corners occupy the same point.
/// - **Zero area**: the computed squared length of `cross(b - a, c - a)` is
///   below 2^-126. Corners on a straight line meet this condition when
///   the cross product is exact, as for small integer coordinates. Otherwise,
///   rounding may make corners on or nearly on a line count as a thin triangle
///   that a ray through its corners or edges can hit.
/// - **Edge-on**: viewed along the ray, the triangle appears too thin to hit.
///   The test aligns the ray with the axis of its largest direction component
///   and projects the triangle onto the other two axes. It misses when the
///   computed doubled area of this projection has magnitude below
///   2^-126, as when the ray lies in the triangle's plane. Such a ray
///   can miss this triangle without hitting any neighbouring triangle.
///
/// How rounding affects the result:
///
/// - Within a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place)
///   (spacings between representable numbers) of an edge, rounding can change
///   whether a ray hits, but never so that it falls between two triangles.
/// - A ray computed to lie exactly on an edge counts as a hit. For a very small
///   or needle-shaped triangle far from `origin`, rounding can make a ray that
///   misses by much more than a few ULP appear to lie on an edge. Such rays
///   usually miss the triangle's bounding box. A
///   [BVH](https://en.wikipedia.org/wiki/Bounding_volume_hierarchy), which uses
///   boxes to skip groups of triangles, therefore rarely tests them.
/// - Rounding acts as if the corners moved slightly, so a hit point can lie
///   slightly outside the box around `a`, `b` and `c`. A BVH must enlarge its
///   boxes, or test them conservatively, to find every hit.
/// - When the ray is nearly parallel to the triangle's plane, small rounding
///   errors can cause large changes in `t` and `weights`.
///   [`triangle_ray_t_error`] bounds the error in `t` only.
///
/// A ray that starts on the triangle, such as a shadow ray leaving a hit point,
/// can hit that triangle again near `t = 0` when `t_min` is 0. Start such a ray
/// with a small positive `t_min`, or move its origin off the surface.
///
/// Each nonzero coordinate difference between `a`, `b` and `c` must have
/// magnitude from 2^-31 to 2^30, so the
/// zero-area test stays finite and exact for zero-area triangles with small
/// integer corners.
///
/// Known issue: on Metal through wgpu, fast math can change `hit` for rays
/// within a few ULP of an edge. It can also evaluate a shared edge differently
/// for the two triangles, so the watertight guarantee is not promised there. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use
public fn triangle_ray_intersection(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> TriangleRayHit {
    return intersect_sheared_ray(a, b, c, ray_shear(origin, direction), t_min, t_max);
}

fn intersect_sheared_ray(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    ray: PreparedTriangleSegment,
    t_min: f32,
    t_max: f32,
) -> TriangleRayHit {
    let miss = TriangleRayHit(false, 0.0, vec3f(0.0), false);

    // Check for zero area before changing coordinates, since rounding in that
    // change can make a line appear to have area. Check equal corners directly:
    // a fused multiply-add can give even these a tiny nonzero cross product.
    let coincident = all(a == b) || all(b == c) || all(c == a);
    let area_vector = triangle_area_vector(a, b, c);
    if coincident || dot(area_vector, area_vector) < min_normal {
        return miss;
    }

    // View the corners from the ray origin, with the ray along local z.
    let sa = sheared_corner(a, ray);
    let sb = sheared_corner(b, ray);
    let sc = sheared_corner(c, ray);

    // Mixed edge signs put the ray outside the triangle. Otherwise, dividing
    // these values by their sum gives the corner weights.
    let edges = vec3f(
            edge_function(sb.xy, sc.xy),
            edge_function(sc.xy, sa.xy),
            edge_function(sa.xy, sb.xy),
        );
    let determinant = edges.x + edges.y + edges.z;
    let mixed = any(edges < vec3f(0.0)) && any(edges > vec3f(0.0));
    if mixed || abs(determinant) < min_normal {
        return miss;
    }

    // Find the hit location from the corner weights and check its ray
    // parameter against the requested interval.
    let weights = edges / determinant;
    let t = dot(weights, vec3f(sa.z, sb.z, sc.z)) / ray.along;
    if !(t >= t_min && t <= t_max) {
        return miss;
    }
    return TriangleRayHit(true, t, weights, determinant > 0.0);
}

/// Finds where the segment from `p0` to `p1` meets triangle `a`, `b`, `c`.
///
/// The result is that of
/// [`triangle_ray_intersection(a, b, c, p0, p1 - p0, 0.0, 1.0)`](nibe_gpu::geom::triangle::triangle_ray_intersection):
///
/// - `t` runs from 0 at `p0` to 1 at `p1`, and `p0 + t * (p1 - p0)` locates
///   the hit. Both endpoints are included.
/// - `weights` locate the hit on the triangle, as for the ray test.
/// - `front` says whether the segment, travelling from `p0` to `p1`, meets
///   the front face: the side from which `a`, `b`, `c` appear counter-clockwise.
/// - On a miss, `hit` and `front` are `false`, and `t` and all weights are zero.
///
/// Touching and degenerate cases:
///
/// - **Edge or corner**: a segment computed to pass exactly through an edge or
///   a corner hits.
/// - **Endpoint on the triangle**: hits when the computed `t` lies in [0, 1].
///   For an endpoint within a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place)
///   of the triangle's plane, rounding decides.
/// - **In the triangle's plane**: a segment computed to be edge-on misses,
///   even when it overlaps the triangle. This is the ray test's edge-on rule.
///   Rounding can still give a segment lying exactly in the plane a nonzero
///   projected area, so it can hit, with an arbitrary `t`. A segment nearly
///   parallel to the plane can also hit, with errors in `t` and `weights` that
///   grow as it turns edge-on. Use [`triangle_segment_crossing_grid`] for
///   exact handling of segments in the triangle's plane.
/// - **Zero-length segment**: `p0 == p1` always misses, even when the point
///   lies on the triangle.
/// - **Zero-area triangle**: misses, under the same rules as the ray test.
///
/// The test is watertight in the same way as the ray test. A segment that
/// crosses an edge or corner shared by several triangles, with identical corner
/// values, hits at least one of them, and can hit all of them when it lies
/// exactly on the shared edge or corner. This requires testing the same `p0`
/// and `p1`, in the same order, against each triangle in the same shader. It
/// does not cover an endpoint within rounding of the triangles near the shared
/// edge: each triangle computes its own `t`, so all of them can reject it.
///
/// Use `triangle_segment_crossing_grid` when the answer must be exact,
/// including touching and coplanar segments, and consistent across every
/// triangle sharing an edge or corner. Woop, Benthin and Wald's watertight
/// test recomputes edge values that come out exactly zero in double precision;
/// WGSL has no double precision, and the grid function serves that purpose
/// here.
///
/// Each nonzero coordinate difference between `a`, `b` and `c` must have
/// magnitude from 2^-31 to 2^30, as
/// for the ray test.
///
/// Known issue: on Metal through wgpu, fast math can change `hit` for segments
/// within a few ULP of an edge, and the watertight guarantee is not promised
/// there. See [known issues](../known_issues.md#fast-math-on-metal).
@must_use
public fn triangle_segment_intersection(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    p0: vec3f,
    p1: vec3f,
) -> TriangleRayHit {
    return triangle_segment_intersection_prepared(a, b, c, prepare_triangle_segment(p0, p1));
}

/// Prepares the segment from `p0` to `p1` for repeated calls to
/// [`triangle_segment_intersection_prepared`]. Equal endpoints give a
/// segment that always misses.
@must_use public fn prepare_triangle_segment(p0: vec3f, p1: vec3f) -> PreparedTriangleSegment {
    let direction = p1 - p0;
    if all(direction == vec3f(0.0)) {
        return PreparedTriangleSegment(p0, vec3u(0u, 1u, 2u), vec2f(0.0), 0.0);
    }
    return ray_shear(p0, direction);
}

/// Finds where a segment from [`prepare_triangle_segment`] meets triangle
/// `a`, `b`, `c`. Pass the prepared value unchanged for each triangle.
///
/// The input limits, rounding and hit rules of [`triangle_segment_intersection`]
/// apply. Both endpoints count, with `t` from 0 to 1 in preparation order.
/// A zero-length segment always misses. See [`TriangleRayHit`] for the
/// corner weights, face orientation and miss values.
///
/// Known issue: on Metal through wgpu, fast math can change `hit` for segments
/// within a few ULP of an edge, and the watertight guarantee is not promised
/// there. See [known issues](../known_issues.md#fast-math-on-metal).
@must_use
public fn triangle_segment_intersection_prepared(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    segment: PreparedTriangleSegment,
) -> TriangleRayHit {
    if segment.along == 0.0 {
        return TriangleRayHit(false, 0.0, vec3f(0.0), false);
    }
    return intersect_sheared_ray(a, b, c, segment, 0.0, 1.0);
}

/// Returns an upper bound on the absolute difference between `hit.t` and the
/// exact `t` where the ray meets the triangle's plane.
///
/// Pass the `hit` from [`triangle_ray_intersection`] with the same corners,
/// `origin` and `direction`. The same input limits apply. The bound treats
/// these inputs as exact.
///
/// If the result is `error`, the plane crossing lies between `hit.t - error`
/// and `hit.t + error`. Like `t`, the bound measures distance only when
/// `direction` has unit length. It covers only `t`. The corner `weights` have
/// their own errors, and computing `origin + t * direction` rounds again.
///
/// Use the bound to:
///
/// - **Start a new ray off the surface.** The ray has not yet crossed the plane
///   at `hit.t - error`. Move back a little farther to cover the rounding of the
///   new origin.
/// - **Search for closer hits.** Pass `hit.t + error` as `t_max` to
///   [`box_ray_interval_conservative_3d`](nibe_gpu::geom::box::box_ray_interval_conservative_3d),
///   so rounding in `hit.t` does not rule out a box that holds a closer triangle.
///   Pad each bounding box too. Rounding can shift the triangle slightly,
///   placing a hit just outside the box. The error bound for `t` does not
///   cover this shift.
/// - **Ignore hits too close to the start.** Reject a hit when
///   `hit.t - error <= t_min`. The true crossing could be at or before `t_min`.
///
/// The bound is often tens of times larger than the actual error. It grows for
/// thin triangles and as the ray becomes parallel to the triangle's plane.
///
/// A miss returns zero. If the triangle is too close to edge-on to give a
/// reliable bound, the result is the largest finite `f32` (about 3.4e38).
/// Check for this value before adding the bound to `hit.t`.
///
/// Known issue: on Metal through wgpu, fast math may change the order of
/// operations, so the error bound is not guaranteed. Tests have found no
/// case where the bound was too small.
/// See [known issues](../known_issues.md#fast-math-on-metal).
@must_use
public fn triangle_ray_t_error(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    origin: vec3f,
    direction: vec3f,
    hit: TriangleRayHit,
) -> f32 {
    return sheared_t_error(a, b, c, ray_shear(origin, direction), hit);
}

/// Returns an upper bound on the absolute error in `hit.t` as a fraction of
/// the segment's length. The exact `t` is where the line through `p0` and
/// `p1` meets the triangle's plane, with 0 at `p0` and 1 at `p1`.
///
/// Pass the `hit` from [`triangle_segment_intersection`] with the same corners
/// and endpoints in the same order. The same input limits apply. The bound
/// includes rounding in `p1 - p0` and covers only `t`.
///
/// A miss returns zero. A hit too close to edge-on for a reliable bound
/// returns the largest finite `f32`. See [`triangle_ray_t_error`] for the
/// limits of the bound.
///
/// Known issue: on Metal through wgpu, fast math may change the order of
/// operations, so the error bound is not guaranteed. Tests have found no
/// case where the bound was too small.
/// See [known issues](../known_issues.md#fast-math-on-metal).
@must_use
public fn triangle_segment_t_error(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    p0: vec3f,
    p1: vec3f,
    hit: TriangleRayHit,
) -> f32 {
    return triangle_segment_t_error_prepared(a, b, c, prepare_triangle_segment(p0, p1), hit);
}

/// Returns the same absolute error bound on `hit.t` as [`triangle_segment_t_error`],
/// including rounding in `p1 - p0`.
///
/// Pass the `hit` from [`triangle_segment_intersection_prepared`] with the
/// same corners and the same prepared `segment`. The same input limits apply.
/// A miss returns zero. A hit too close to edge-on for a reliable bound
/// returns the largest finite `f32`.
///
/// Known issue: on Metal through wgpu, fast math may change the order of
/// operations, so the error bound is not guaranteed. Tests have found no
/// case where the bound was too small.
/// See [known issues](../known_issues.md#fast-math-on-metal).
@must_use
public fn triangle_segment_t_error_prepared(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    segment: PreparedTriangleSegment,
    hit: TriangleRayHit,
) -> f32 {
    return sheared_t_error(a, b, c, segment, hit);
}

// Separate the error in `t` into a sideways displacement and depth rounding.
// Divide the three rounded edge values by their sum in exact arithmetic.
// These weights sum to one, so the weighted average of the original corners
// is a point P on the exact plane. In local axes, P has the same depth as
// the ray at some T but differs from it by (rx, ry, 0).
//
// Let n be the exact plane normal and use the exact direction
// along * (shear.x, shear.y, 1). Since P and the ray at the exact crossing t
// lie in the same plane, their difference is perpendicular to n. Thus
//
//     T - t = -(n.x * rx + n.y * ry) / (along * dot(n, (shear, 1)))
//
// First-order error counts use u = 2^-24. Each add, subtract or multiply
// costs at most 1u and division costs 5u (2.5 ULP). Count each product
// separately before summing magnitudes so cancellation cannot hide error.
//
// - Shear ratio, 7u. Forming a segment direction costs 1u in each of the
//   numerator and denominator, then division costs 5u.
// - Sheared x, 2u * |offset.x| + 10u * |shear.x * offset.z|. Both terms
//   include an offset subtraction and the final subtraction. The second
//   also includes the shear and a multiply. The same holds for y.
// - Edge value, 2u per product for multiplication and subtraction. Add
//   3 * min_normal for possible underflow in both products and their difference.
// - Normal component, 4u per product for two coordinate differences, a
//   multiply and a subtraction.
// - Facing, at most 14u per term for the normal (4u), shear (7u) and
//   three-term dot product (3u). Use 15u to bound the denominator safely.
// - Depth converted to t, 17u per term. Summing the edges costs 2u,
//   dividing to get each weight 5u, subtracting the origin 1u, the dot
//   product 3u, forming a segment's `along` 1u and the final division 5u.
//
// The factor 1.01 allows for higher-order terms and rounding in the bound.
// Relative counts assume normal results. Each operation that underflows can
// add up to `min_normal`, so allow 16 of these in the displacement and in the
// depth, and one more in the final division.
fn sheared_t_error(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    ray: PreparedTriangleSegment,
    hit: TriangleRayHit,
) -> f32 {
    const u = 5.9604644775390625e-8;
    const largest = 3.4028234663852886e38;
    if !hit.hit {
        return 0.0;
    }

    // Keep the magnitudes of both products in each normal component.
    // Their difference can be small even when both products are large.
    let ab = b - a;
    let ac = c - a;
    let normal = local_axes(cross(ab, ac), ray);
    let products = local_axes(abs(ab.yzx * ac.zxy) + abs(ab.zxy * ac.yzx), ray);

    // Near parallel, rounding can obscure the angle between ray and plane.
    // Otherwise use a lower bound on the denominator to convert a sideways
    // displacement into a change in depth.
    let slope = vec3f(ray.shear, 1.0);
    let facing = abs(dot(normal, slope));
    let facing_error = 15.0 * u * dot(products, abs(slope));
    if !(facing > 2.0 * facing_error) {
        return largest;
    }
    let steepness = (abs(normal.xy) + 4.0 * u * products.xy) / (facing - facing_error);

    // Recompute the projected area and bound each edge's rounding error.
    let sa = sheared_corner(a, ray);
    let sb = sheared_corner(b, ray);
    let sc = sheared_corner(c, ray);
    let determinant = abs(
            edge_function(sb.xy, sc.xy) + edge_function(sc.xy, sa.xy) + edge_function(sa.xy, sb.xy),
        );
    let edge_errors = 2.0 * u * vec3f(
            dot(abs(sb.xy), abs(sc.yx)),
            dot(abs(sc.xy), abs(sa.yx)),
            dot(abs(sa.xy), abs(sb.yx)),
        ) + 3.0 * min_normal;
    let total_edge_error = edge_errors.x + edge_errors.y + edge_errors.z;

    // Nonnegative weights bound the displacement by the weighted distances
    // to the corners. When the area is reliable, try a tighter bound too.
    // Exact edge values would place the weighted projected point at zero,
    // so only the edge errors contribute to its displacement.
    let xs = abs(vec3f(sa.x, sb.x, sc.x));
    let ys = abs(vec3f(sa.y, sb.y, sc.y));
    var miss = vec2f(dot(hit.weights, xs), dot(hit.weights, ys));
    if determinant > 4.0 * total_edge_error {
        let weight_errors = edge_errors / (determinant - 2.0 * total_edge_error);
        miss = min(miss, vec2f(dot(weight_errors, xs), dot(weight_errors, ys)));
    }

    // Include the displacement from translating and shearing each corner.
    let depths = abs(vec3f(sa.z, sb.z, sc.z));
    let offsets =
        hit.weights.x * abs(local_axes(a - ray.origin, ray).xy)
        + hit.weights.y * abs(local_axes(b - ray.origin, ray).xy)
        + hit.weights.z * abs(local_axes(c - ray.origin, ray).xy);
    let depth = dot(hit.weights, depths);
    miss += u * (2.0 * offsets + 10.0 * abs(ray.shear) * depth) + 16.0 * min_normal;

    // Add depth rounding before converting from local z to ray units.
    // Return the largest finite value if the division would overflow.
    let depth_error = 1.01 * (17.0 * u * depth + dot(steepness, miss)) + 16.0 * min_normal;
    let along = abs(ray.along);
    if depth_error >= min(along, 1.0) * largest {
        return largest;
    }
    return depth_error / along + min_normal;
}

// Reorder `v` so local z follows the ray's largest direction component.
fn local_axes(v: vec3f, ray: PreparedTriangleSegment) -> vec3f {
    return vec3f(v[ray.axes.x], v[ray.axes.y], v[ray.axes.z]);
}

// Returns `v` without the coordinate on `axis`, keeping the other two in
// cyclic order (`yz`, `zx` or `xy`) so that orientation signs match the
// matching component of a 3D cross product.
fn drop_axis_i32(v: vec3i, axis: u32) -> vec2i {
    if axis == 0u {
        return v.yz;
    }
    if axis == 1u {
        return v.zx;
    }
    return v.xy;
}

// Returns 0 when the segment `p0 p1`, lying in the plane of triangle
// `a b c`, shares a point with the closed triangle, and -1 otherwise,
// including for collinear or coincident corners. Projecting onto a
// coordinate plane along which the triangle keeps nonzero area maps its
// plane one-to-one, so the 2D answer is the 3D answer.
fn coplanar_segment_crossing_grid_i32(a: vec3i, b: vec3i, c: vec3i, p0: vec3i, p1: vec3i) -> i32 {
    // Drop the first axis whose projection keeps the triangle's area. The
    // projected orientation is that component of `cross(b - a, c - a)`.
    var axis = 0u;
    var turn = orient2d_grid(a.yz, b.yz, c.yz);
    if turn == 0i {
        axis = 1u;
        turn = orient2d_grid(a.zx, b.zx, c.zx);
    }
    if turn == 0i {
        axis = 2u;
        turn = orient2d_grid(a.xy, b.xy, c.xy);
    }
    if turn == 0i {
        return -1i;
    }
    let pa = drop_axis_i32(a, axis);
    let pb = drop_axis_i32(b, axis);
    let pc = drop_axis_i32(c, axis);
    let q0 = drop_axis_i32(p0, axis);
    let q1 = drop_axis_i32(p1, axis);

    // The segment meets the triangle when `q0` is inside or on it, or when
    // the segment meets an edge. A segment that starts outside and ends inside
    // must cross an edge.
    let inside = turn * orient2d_grid(pa, pb, q0) >= 0i && turn * orient2d_grid(pb, pc, q0) >= 0i
        && turn * orient2d_grid(pc, pa, q0) >= 0i;
    let meets =
        inside || segments_intersect_grid(q0, q1, pa, pb) || segments_intersect_grid(q0, q1, pb, pc)
        || segments_intersect_grid(q0, q1, pc, pa);
    return select(-1i, 0i, meets);
}

/// Classifies how the segment from `p0` to `p1` meets triangle `a`, `b`, `c`
/// on integer grid coordinates. The triangle includes its edges and corners.
///
/// - `1`, **crossing**: `p0` and `p1` lie strictly on opposite sides of the
///   triangle's plane, and the segment passes strictly through the triangle's interior.
/// - `0`, **touching**: they share at least one point without crossing. The
///   segment passes through an edge or a corner, an endpoint lies on the
///   triangle, or the segment lies in the triangle's plane and meets the
///   triangle.
/// - `-1`, **apart**: no shared point.
///
/// Special cases:
///
/// - **Zero-length segment**: the point `p0` gives `0` when it lies on the
///   triangle and `-1` otherwise.
/// - **Collinear or coincident corners**: every segment gives `-1`, even one
///   through the corners.
///
/// The result is exact, and doesn't change when the corners or the endpoints
/// are given in another order. Triangles sharing an edge or corner therefore
/// agree: a segment through a shared edge or corner touches each triangle
/// containing that point and crosses none of them.
///
/// Use `result > 0i` to accept only proper crossings, for example to find
/// where two meshes pass through each other while ignoring triangles that
/// merely share a boundary, and `result >= 0i` to accept any contact. The
/// latter is the same test as CGAL's `do_intersect` for a segment and a
/// triangle, which reports any shared point.
///
/// Requires, on each axis, the largest and smallest coordinate among `a`,
/// `b`, `c`, `p0` and `p1` to differ by at most 2^31 - 1. The module guide of
/// `nibe_gpu::geom::predicates` explains how to convert positions to grid
/// coordinates.
///
@must_use
public fn triangle_segment_crossing_grid(
    a: vec3i,
    b: vec3i,
    c: vec3i,
    p0: vec3i,
    p1: vec3i,
) -> i32 {
    // Find which side of the triangle's plane each endpoint lies on.
    let side0 = orient3d_grid(a, b, c, p0);
    let side1 = orient3d_grid(a, b, c, p1);
    if side0 * side1 > 0i {
        return -1i;
    }
    if side0 == 0i && side1 == 0i {
        return coplanar_segment_crossing_grid_i32(a, b, c, p0, p1);
    }

    // The segment's line meets the plane at one point. The sign of each edge
    // with respect to the line says which side of that edge the point lies
    // on: mixed signs put it outside, and a zero puts it on the edge's line.
    let edges = vec3i(
            orient3d_grid(p0, p1, a, b),
            orient3d_grid(p0, p1, b, c),
            orient3d_grid(p0, p1, c, a),
        );
    if any(edges < vec3i(0i)) && any(edges > vec3i(0i)) {
        return -1i;
    }

    // Inside or on the triangle: a crossing needs both endpoints off the
    // plane and the point strictly inside every edge.
    let crosses = side0 * side1 < 0i && all(edges != vec3i(0i));
    return select(0i, 1i, crosses);
}

// Sign of dot(cross(u, v), (e, e², e³)) for sufficiently small positive e.
// The first nonzero coefficient decides. Each product is below 2^62 in
// magnitude, so the difference fits in signed 64 bits. Calling orient2d_grid
// with (0, u, v) could exceed its span limit when u and v have opposite signs.
fn perturbed_normal_sign(u: vec3i, v: vec3i) -> i32 {
    let x = sign_i64(sub_i64(mul_wide_i32(u.y, v.z), mul_wide_i32(u.z, v.y)));
    if x != 0i {
        return x;
    }
    let y = sign_i64(sub_i64(mul_wide_i32(u.z, v.x), mul_wide_i32(u.x, v.z)));
    if y != 0i {
        return y;
    }
    return sign_i64(sub_i64(mul_wide_i32(u.x, v.y), mul_wide_i32(u.y, v.x)));
}

fn perturbed_edge_sign(p0: vec3i, p1: vec3i, a: vec3i, b: vec3i) -> i32 {
    let side = orient3d_grid(p0, p1, a, b);
    if side != 0i {
        return side;
    }
    // Translating both endpoints by t leaves d = p1 - p0 fixed. Expanding
    // det(d, a - p0 - t, b - a) adds dot(cross(d, b - a), t).
    return perturbed_normal_sign(p1 - p0, b - a);
}

/// Returns whether the segment from `p0` to `p1` crosses the interior of
/// triangle `a`, `b`, `c` after translating both endpoints by
/// $`(\epsilon, \epsilon^2, \epsilon^3)`$ for all sufficiently small positive
/// $`\epsilon`$. The test is exact and symbolic. Reversing the segment or
/// permuting the corners leaves the answer unchanged. Axis order matters.
///
/// Count a crossing strictly between the translated endpoints. An endpoint
/// on the original plane moves to the side given by the first nonzero
/// component of `cross(b - a, c - a)` in x, y, z order. Coplanar segments,
/// zero-length segments and triangles with zero area always give `false`.
/// Use [`triangle_segment_crossing_grid`] to classify unshifted contacts.
///
/// A crossing strictly between the original endpoints at a shared edge or
/// vertex counts exactly once if the incident triangles project along the
/// segment onto a tiling of a neighborhood of the hit without overlap.
/// The translation moves the projected hit off every edge line, since each
/// line lifts to a plane with a nonzero normal and the first nonzero normal
/// component determines the shift across it. The hit stays in that
/// neighborhood, so exactly one projected interior contains it. Its plane
/// intersection stays between the endpoints by continuity.
///
/// At an open boundary the shift can leave the surface. At a tangent fold
/// the projections can overlap, so both faces or neither can count.
///
/// Requires a coordinate span of at most 2^31 - 1 on each axis across all
/// five input points.
///
@must_use
public fn triangle_segment_crossing_perturbed_grid(
    a: vec3i,
    b: vec3i,
    c: vec3i,
    p0: vec3i,
    p1: vec3i,
) -> bool {
    let side0 = orient3d_grid(a, b, c, p0);
    let side1 = orient3d_grid(a, b, c, p1);
    // Equal sides remain equal, including two zeros. For a single zero,
    // translating the endpoint adds the normal dotted with the shift.
    if side0 == side1 {
        return false;
    }
    if side0 == 0i || side1 == 0i {
        if perturbed_normal_sign(b - a, c - a) == side0 + side1 {
            return false;
        }
    }

    let edges = vec3i(
            perturbed_edge_sign(p0, p1, a, b),
            perturbed_edge_sign(p0, p1, b, c),
            perturbed_edge_sign(p0, p1, c, a),
        );
    return all(edges > vec3i(0i)) || all(edges < vec3i(0i));
}

// Returns `numerator / denominator` limited to `[0, 1]`.
// Requires a nonnegative denominator. Check the limits before dividing so
// an oversized quotient cannot overflow. With a zero denominator, return
// 0 for a nonpositive numerator and 1 otherwise.
fn clamped_ratio(numerator: f32, denominator: f32) -> f32 {
    if numerator <= 0.0 {
        return 0.0;
    }
    if numerator >= denominator {
        return 1.0;
    }
    return numerator / denominator;
}

/// The result of [`triangle_closest_point_2d`]: corner weights locating
/// the nearest point on the triangle, and its squared distance from the query.
/// @family TriangleClosestPoint
/// @variant dim=2d
public struct TriangleClosestPoint_2d {
    /// Weights in `(a, b, c)` order, locating `weights.x * a + weights.y * b
    /// + weights.z * c`. Each lies in `[0, 1]`; they sum to 1 up to rounding.
    weights: vec3f,

    /// Squared distance from the query to the returned point. Take its square
    /// root to get the distance in the same units as the input coordinates.
    distance_squared: f32,
}

// Finds the nearest point among the triangle's three edges and returns its
// corner weights. Equal computed distances favour `a b`, then `b c`, then
// `c a`. This also handles triangles collapsed to a line or a point.
fn closest_edge_weights_vec2f(p: vec2f, a: vec2f, b: vec2f, c: vec2f) -> vec3f {
    let t_ab = segment_closest_parameter_2d(p, a, b);
    let t_bc = segment_closest_parameter_2d(p, b, c);
    let t_ca = segment_closest_parameter_2d(p, c, a);
    let off_ab = (p - a) - (b - a) * t_ab;
    let off_bc = (p - b) - (c - b) * t_bc;
    let off_ca = (p - c) - (a - c) * t_ca;
    let d_ab = dot(off_ab, off_ab);
    let d_bc = dot(off_bc, off_bc);
    let d_ca = dot(off_ca, off_ca);
    var weights = vec3f(1.0 - t_ab, t_ab, 0.0);
    var best = d_ab;
    if d_bc < best {
        weights = vec3f(0.0, 1.0 - t_bc, t_bc);
        best = d_bc;
    }
    if d_ca < best {
        weights = vec3f(t_ca, 0.0, 1.0 - t_ca);
    }
    return weights;
}

// Returns the given corner weights and the squared distance from `p` to
// the point they describe.
fn weighted_result_vec2f(
    p: vec2f,
    a: vec2f,
    b: vec2f,
    c: vec2f,
    weights: vec3f,
) -> TriangleClosestPoint_2d {
    // Subtract `a` first to preserve small distances when the triangle and
    // query are far from the coordinate origin.
    let offset = (p - a) - (b - a) * weights.y - (c - a) * weights.z;
    return TriangleClosestPoint_2d(weights, dot(offset, offset));
}

// Returns the nearest point's corner weights and squared distance from `p`.
// Checks corners first, then edges, then the interior. Measuring each region
// from `a` avoids inconsistent rounding that could select the wrong region
// for a distant query.
fn closest_point_vec2f(p: vec2f, a: vec2f, b: vec2f, c: vec2f) -> TriangleClosestPoint_2d {
    let ab = b - a;
    let ac = c - a;
    let bc = c - b;

    // Form the cross product at the corner opposite the longest edge to
    // reduce rounding error for thin triangles. In 3D this gives a normal,
    // a vector perpendicular to the triangle; in 2D it gives signed doubled
    // area. Squaring it avoids subtracting nearly equal dot products.
    let ab_ab = dot(ab, ab);
    let ac_ac = dot(ac, ac);
    let bc_bc = dot(bc, bc);

    var normal = cross_2d(ab, ac);
    if ab_ab >= ac_ac && ab_ab >= bc_bc {
        normal = cross_2d(ac, bc);
    } else if ac_ac >= bc_bc {
        normal = cross_2d(ab, bc);
    }

    // If the computed area is too small, find the nearest point on an edge.

    let area_squared = normal * normal;

    if area_squared < min_normal {
        return weighted_result_vec2f(p, a, b, c, closest_edge_weights_vec2f(p, a, b, c));
    }

    // Return corner `a` if it is the nearest point.
    let ap = p - a;
    let d1 = dot(ab, ap);
    let d2 = dot(ac, ap);
    if d1 <= 0.0 && d2 <= 0.0 {
        return weighted_result_vec2f(p, a, b, c, vec3f(1.0, 0.0, 0.0));
    }

    // Measure along `b c` directly to retain accuracy when it is much shorter
    // than the other edges. `to_b` is positive past `b` toward `c`; `to_c` is
    // positive before `c` toward `b`. Both are distances along the edge
    // multiplied by its length.
    let across = dot(bc, ap);
    let to_b = across - dot(bc, ab);
    let to_c = dot(bc, ac) - across;

    // Return `b` or `c` if that corner is the nearest point.
    if d1 >= ab_ab && to_b <= 0.0 {
        return weighted_result_vec2f(p, a, b, c, vec3f(0.0, 1.0, 0.0));
    }
    if d2 >= ac_ac && to_c <= 0.0 {
        return weighted_result_vec2f(p, a, b, c, vec3f(0.0, 0.0, 1.0));
    }

    // Find where a perpendicular from `p` meets the triangle's plane.
    // These are its corner weights multiplied by `area_squared`. A zero or
    // negative weight places it on or outside the edge opposite that corner.

    let vc = normal * cross_2d(ab, ap);
    let vb = normal * cross_2d(ap, ac);

    let va = area_squared - vb - vc;

    // Check whether the nearest point lies on `a b`, `a c` or `b c`.
    if vc <= 0.0 && d1 >= 0.0 && d1 <= ab_ab {
        let s = clamped_ratio(d1, ab_ab);
        return weighted_result_vec2f(p, a, b, c, vec3f(1.0 - s, s, 0.0));
    }
    if vb <= 0.0 && d2 >= 0.0 && d2 <= ac_ac {
        let s = clamped_ratio(d2, ac_ac);
        return weighted_result_vec2f(p, a, b, c, vec3f(1.0 - s, 0.0, s));
    }
    if va <= 0.0 && to_b >= 0.0 && to_c >= 0.0 {
        let s = clamped_ratio(to_b, to_b + to_c);
        return weighted_result_vec2f(p, a, b, c, vec3f(0.0, 1.0 - s, s));
    }

    // The nearest point is in the interior. Clamp rounding errors below zero
    // and divide by the sum to make the weights add to 1. Use the nearest
    // edge instead if the sum is too small to divide safely.
    let face = max(vec3f(va, vb, vc), vec3f(0.0));
    let total = face.x + face.y + face.z;
    if total < min_normal {
        return weighted_result_vec2f(p, a, b, c, closest_edge_weights_vec2f(p, a, b, c));
    }

    // Measure distance to the plane directly, since thin triangles can have
    // inaccurate weights. In 2D the interior contains `p`, so its distance
    // is zero; in 3D the distance is the perpendicular height above the plane.

    return TriangleClosestPoint_2d(face / total, 0.0);
}

/// Returns the closest point on triangle `a`, `b`, `c` to `p`, as corner
/// weights, together with its squared distance from `p`. The triangle includes
/// its edges and interior.
///
/// If `p` is inside the triangle, the closest point is `p` itself, and the
/// distance is zero unless `p` is within rounding of an edge.
///
/// For a triangle with nonzero area, the closest point and its weights are
/// unique. Their accuracy depends on `D`, the distance from `p` to the
/// farthest corner:
///
/// - To get the distance, use `sqrt(distance_squared)`. Its error is at most
///   a few multiples of $`2^{-24} D`$, even for thin triangles.
/// - For a closest point on an edge or corner, the point described by the
///   returned weights is within a few multiples of $`2^{-24} D`$ of the true
///   closest point. For an interior point, this bound grows by
///   $`1 / \sin(\text{smallest angle})`$. A thin triangle's interior weights
///   are therefore much less precise than its distance.
/// - When `p` is far from the triangle compared with the triangle's size,
///   these errors can exceed the triangle's size. The weights can then select
///   any nearby part of it, such as a corner or the middle of an edge.
///
/// A triangle counts as having zero area when its computed doubled area,
/// squared, is below 2^-126. The doubled area is the length of the cross
/// product of two edges. Corners at the same point always meet this condition.
/// Corners on a straight line do so when the cross product is exact, as for
/// small integer coordinates; rounding can otherwise give a nonzero area.
///
/// For a triangle treated as zero-area, the result comes from the nearest
/// edge, with zero weight for the opposite corner. Equal computed distances
/// favour `a b`, then `b c`, then `c a`. A zero-length edge represents its
/// starting corner, as in `nibe_gpu::geom::segment`.
///
/// Each nonzero coordinate difference between `p`, `a`, `b` and `c` must have
/// magnitude from 2^-31 to 2^30.
/// This keeps products of four differences normal and their sums finite.
///
/// @family triangle_closest_point
/// @variant dim=2d
@must_use
public fn triangle_closest_point_2d(
    p: vec2f,
    a: vec2f,
    b: vec2f,
    c: vec2f,
) -> TriangleClosestPoint_2d {
    return closest_point_vec2f(p, a, b, c);
}

/// The result of [`triangle_closest_point_3d`]: corner weights locating
/// the nearest point on the triangle, and its squared distance from the query.
/// @family TriangleClosestPoint
/// @variant dim=3d
public struct TriangleClosestPoint_3d {
    /// Weights in `(a, b, c)` order, locating `weights.x * a + weights.y * b
    /// + weights.z * c`. Each lies in `[0, 1]`; they sum to 1 up to rounding.
    weights: vec3f,

    /// Squared distance from the query to the returned point. Take its square
    /// root to get the distance in the same units as the input coordinates.
    distance_squared: f32,
}

// Finds the nearest point among the triangle's three edges and returns its
// corner weights. Equal computed distances favour `a b`, then `b c`, then
// `c a`. This also handles triangles collapsed to a line or a point.
fn closest_edge_weights_vec3f(p: vec3f, a: vec3f, b: vec3f, c: vec3f) -> vec3f {
    let t_ab = segment_closest_parameter_3d(p, a, b);
    let t_bc = segment_closest_parameter_3d(p, b, c);
    let t_ca = segment_closest_parameter_3d(p, c, a);
    let off_ab = (p - a) - (b - a) * t_ab;
    let off_bc = (p - b) - (c - b) * t_bc;
    let off_ca = (p - c) - (a - c) * t_ca;
    let d_ab = dot(off_ab, off_ab);
    let d_bc = dot(off_bc, off_bc);
    let d_ca = dot(off_ca, off_ca);
    var weights = vec3f(1.0 - t_ab, t_ab, 0.0);
    var best = d_ab;
    if d_bc < best {
        weights = vec3f(0.0, 1.0 - t_bc, t_bc);
        best = d_bc;
    }
    if d_ca < best {
        weights = vec3f(t_ca, 0.0, 1.0 - t_ca);
    }
    return weights;
}

// Returns the given corner weights and the squared distance from `p` to
// the point they describe.
fn weighted_result_vec3f(
    p: vec3f,
    a: vec3f,
    b: vec3f,
    c: vec3f,
    weights: vec3f,
) -> TriangleClosestPoint_3d {
    // Subtract `a` first to preserve small distances when the triangle and
    // query are far from the coordinate origin.
    let offset = (p - a) - (b - a) * weights.y - (c - a) * weights.z;
    return TriangleClosestPoint_3d(weights, dot(offset, offset));
}

// Returns the nearest point's corner weights and squared distance from `p`.
// Checks corners first, then edges, then the interior. Measuring each region
// from `a` avoids inconsistent rounding that could select the wrong region
// for a distant query.
fn closest_point_vec3f(p: vec3f, a: vec3f, b: vec3f, c: vec3f) -> TriangleClosestPoint_3d {
    let ab = b - a;
    let ac = c - a;
    let bc = c - b;

    // Form the cross product at the corner opposite the longest edge to
    // reduce rounding error for thin triangles. In 3D this gives a normal,
    // a vector perpendicular to the triangle; in 2D it gives signed doubled
    // area. Squaring it avoids subtracting nearly equal dot products.
    let ab_ab = dot(ab, ab);
    let ac_ac = dot(ac, ac);
    let bc_bc = dot(bc, bc);

    var normal = cross(ab, ac);
    if ab_ab >= ac_ac && ab_ab >= bc_bc {
        normal = cross(ac, bc);
    } else if ac_ac >= bc_bc {
        normal = cross(ab, bc);
    }

    // If the computed area is too small, find the nearest point on an edge.

    let area_squared = dot(normal, normal);

    if area_squared < min_normal {
        return weighted_result_vec3f(p, a, b, c, closest_edge_weights_vec3f(p, a, b, c));
    }

    // Return corner `a` if it is the nearest point.
    let ap = p - a;
    let d1 = dot(ab, ap);
    let d2 = dot(ac, ap);
    if d1 <= 0.0 && d2 <= 0.0 {
        return weighted_result_vec3f(p, a, b, c, vec3f(1.0, 0.0, 0.0));
    }

    // Measure along `b c` directly to retain accuracy when it is much shorter
    // than the other edges. `to_b` is positive past `b` toward `c`; `to_c` is
    // positive before `c` toward `b`. Both are distances along the edge
    // multiplied by its length.
    let across = dot(bc, ap);
    let to_b = across - dot(bc, ab);
    let to_c = dot(bc, ac) - across;

    // Return `b` or `c` if that corner is the nearest point.
    if d1 >= ab_ab && to_b <= 0.0 {
        return weighted_result_vec3f(p, a, b, c, vec3f(0.0, 1.0, 0.0));
    }
    if d2 >= ac_ac && to_c <= 0.0 {
        return weighted_result_vec3f(p, a, b, c, vec3f(0.0, 0.0, 1.0));
    }

    // Find where a perpendicular from `p` meets the triangle's plane.
    // These are its corner weights multiplied by `area_squared`. A zero or
    // negative weight places it on or outside the edge opposite that corner.

    let vc = dot(normal, cross(ab, ap));
    let vb = dot(normal, cross(ap, ac));

    let va = area_squared - vb - vc;

    // Check whether the nearest point lies on `a b`, `a c` or `b c`.
    if vc <= 0.0 && d1 >= 0.0 && d1 <= ab_ab {
        let s = clamped_ratio(d1, ab_ab);
        return weighted_result_vec3f(p, a, b, c, vec3f(1.0 - s, s, 0.0));
    }
    if vb <= 0.0 && d2 >= 0.0 && d2 <= ac_ac {
        let s = clamped_ratio(d2, ac_ac);
        return weighted_result_vec3f(p, a, b, c, vec3f(1.0 - s, 0.0, s));
    }
    if va <= 0.0 && to_b >= 0.0 && to_c >= 0.0 {
        let s = clamped_ratio(to_b, to_b + to_c);
        return weighted_result_vec3f(p, a, b, c, vec3f(0.0, 1.0 - s, s));
    }

    // The nearest point is in the interior. Clamp rounding errors below zero
    // and divide by the sum to make the weights add to 1. Use the nearest
    // edge instead if the sum is too small to divide safely.
    let face = max(vec3f(va, vb, vc), vec3f(0.0));
    let total = face.x + face.y + face.z;
    if total < min_normal {
        return weighted_result_vec3f(p, a, b, c, closest_edge_weights_vec3f(p, a, b, c));
    }

    // Measure distance to the plane directly, since thin triangles can have
    // inaccurate weights. In 2D the interior contains `p`, so its distance
    // is zero; in 3D the distance is the perpendicular height above the plane.

    let height = dot(ap, normal) / sqrt(area_squared);
    return TriangleClosestPoint_3d(face / total, height * height);
}

/// Returns the closest point on triangle `a`, `b`, `c` to `p`, as corner
/// weights, together with its squared distance from `p`. The triangle includes
/// its edges and interior.
///
/// Drop a perpendicular from `p` to the triangle's plane. If it lands inside
/// the triangle, that is the closest point.
///
/// For a triangle with nonzero area, the closest point and its weights are
/// unique. Their accuracy depends on `D`, the distance from `p` to the
/// farthest corner:
///
/// - To get the distance, use `sqrt(distance_squared)`. Its error is at most
///   a few multiples of $`2^{-24} D / \sin(\text{largest angle})`$.
///   When the largest angle is not close to 180°, this reduces to a few
///   multiples of $`2^{-24} D`$. This includes needles: long, thin triangles
///   whose largest angle is near 90°. Slivers, with all three corners nearly
///   on a line and a largest angle close to 180°, lose accuracy in the
///   triangle's plane and therefore in the distance to a point above it.
/// - For a closest point on an edge or corner, the point described by the
///   returned weights is within a few multiples of $`2^{-24} D`$ of the true
///   closest point. For an interior point, this bound grows by
///   $`1 / \sin(\text{smallest angle})`$. A thin triangle's interior weights
///   are therefore much less precise than its distance.
/// - When `p` is far from the triangle compared with the triangle's size,
///   these errors can exceed the triangle's size. The weights can then select
///   any nearby part of it, such as a corner or the middle of an edge.
///
/// A triangle counts as having zero area when its computed doubled area,
/// squared, is below 2^-126. The doubled area is the length of the cross
/// product of two edges. Corners at the same point always meet this condition.
/// Corners on a straight line do so when the cross product is exact, as for
/// small integer coordinates; rounding can otherwise give a nonzero area.
///
/// For a triangle treated as zero-area, the result comes from the nearest
/// edge, with zero weight for the opposite corner. Equal computed distances
/// favour `a b`, then `b c`, then `c a`. A zero-length edge represents its
/// starting corner, as in `nibe_gpu::geom::segment`.
///
/// Each nonzero coordinate difference between `p`, `a`, `b` and `c` must have
/// magnitude from 2^-31 to 2^30.
/// This keeps products of four differences normal and their sums finite.
///
/// @family triangle_closest_point
/// @variant dim=3d
@must_use
public fn triangle_closest_point_3d(
    p: vec3f,
    a: vec3f,
    b: vec3f,
    c: vec3f,
) -> TriangleClosestPoint_3d {
    return closest_point_vec3f(p, a, b, c);
}
