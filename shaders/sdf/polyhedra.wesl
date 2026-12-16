// Generated from src/shaders/sdf/polyhedra.wesl.j2. Do not edit.
//! Exact Euclidean signed distances to regular polyhedra centred on the origin.
//! Distances are negative inside, zero on the surface and positive outside.
//! Rounding near the surface can change the sign. Very small exterior
//! distances can round to zero when offset components smaller than 2^-63
//! in magnitude have squares that flush to zero.

import nibe_gpu::math::consts::{golden_ratio, sqrt_2, sqrt_3};
import nibe_gpu::sdf::primitives::sdf_equilateral_triangle;

// Both folds put the point in the cone from the origin through the face
// with normal (1, 1, 1) / sqrt(3). Reflecting a surface point across a
// cone wall it violates brings it closer to the folded query point, with
// a tie when the query lies on that wall. So a nearest point lies on this
// face. Its plane projection suffices inside the solid. Outside,
// combine the normal gap with the lateral distance to the filled triangle.
@must_use fn face_distance(p: vec3f, tangent: vec3f, inradius: f32, half_edge: f32) -> f32 {
    let normal = vec3f(1.0 / sqrt_3);
    let height = dot(p, normal) - inradius;
    if height <= 0.0 {
        return height;
    }
    let uv = vec2f(dot(p, tangent), dot(p, cross(normal, tangent)));
    let lateral = sdf_equilateral_triangle(uv, half_edge / sqrt_3);
    return length(vec2f(height, max(lateral, 0.0)));
}

/// Returns the signed distance from `point` to a regular tetrahedron centred
/// on the origin. Its vertices are `(-1, 1, 1)`, `(1, -1, 1)`, `(1, 1, -1)`
/// and `(-1, -1, -1)`, each scaled by `radius / sqrt(3)`.
///
/// `radius` is the nonnegative distance to each vertex from the origin.
/// Zero gives the distance to the origin.
@must_use public fn sdf_tetrahedron(point: vec3f, radius: f32) -> f32 {
    // Flipping two signs preserves the solid. Maximise the coordinate sum
    // by flipping the pair with the most negative sum, if any.
    let pairs = point.yzx + point.zxy;
    var p = point;
    if pairs.x < 0.0 && pairs.x <= min(pairs.y, pairs.z) {
        p *= vec3f(1.0, -1.0, -1.0);
    } else if pairs.y < 0.0 && pairs.y <= pairs.z {
        p *= vec3f(-1.0, 1.0, -1.0);
    } else if pairs.z < 0.0 {
        p *= vec3f(-1.0, -1.0, 1.0);
    }

    let tangent = vec3f(0.0, 1.0, -1.0) / sqrt_2;
    return face_distance(p, tangent, radius / 3.0, radius * (sqrt_2 / sqrt_3));
}

/// Returns the signed distance from `point` to a regular icosahedron centred
/// on the origin. Its vertices are `(0, ±1, ±φ)` and their cyclic permutations,
/// with independent signs and φ the golden ratio. Scale each vertex by
/// `radius / sqrt(1 + φ²)`.
///
/// `radius` is the nonnegative distance to each vertex from the origin.
/// Zero gives the distance to the origin.
@must_use public fn sdf_icosahedron(point: vec3f, radius: f32) -> f32 {
    // The positive octant holds the face through (0, 1, φ), (1, φ, 0)
    // and (φ, 0, 1), plus half of each adjacent face. The plane through
    // the first and last vertices and the origin has unit normal wall.
    // At most one wall separates p from the central face.
    let phi = golden_ratio;
    let wall = 0.5 * vec3f(phi - 1.0, phi, -1.0);
    var p = abs(point);
    if dot(p, wall) < 0.0 {
        p = reflect(p, wall);
    } else if dot(p, wall.yzx) < 0.0 {
        p = reflect(p, wall.yzx);
    } else if dot(p, wall.zxy) < 0.0 {
        p = reflect(p, wall.zxy);
    }

    let tangent = 0.5 * vec3f(1.0 - phi, phi, -1.0);
    let half_edge = radius / sqrt(1.0 + phi * phi);
    return face_distance(p, tangent, half_edge * ((1.0 + phi) / sqrt_3), half_edge);
}
