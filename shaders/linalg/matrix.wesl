// Generated from src/shaders/linalg/matrix.wesl.j2. Do not edit.
//! Matrix operations that WGSL lacks: [inverse](https://en.wikipedia.org/wiki/Invertible_matrix), [cofactor](https://en.wikipedia.org/wiki/Minor_%28linear_algebra%29#Cofactor_expansion_of_the_determinant) and [adjugate](https://en.wikipedia.org/wiki/Adjugate_matrix) matrices,
//! [outer products](https://en.wikipedia.org/wiki/Outer_product), [symmetric eigendecomposition](nibe_gpu::linalg::matrix::symmetric_eigen_2x2), [quadratic forms](nibe_gpu::linalg::matrix::symmetric_quadratic_form_2x2),
//! [solving symmetric systems](nibe_gpu::linalg::matrix::positive_definite_solve_3x3) and the [cross-product matrix](https://en.wikipedia.org/wiki/Cross_product#Conversion_to_matrix_multiplication).
//!
//! WGSL already provides `determinant` and `transpose`. Matrices are
//! [column-major](https://en.wikipedia.org/wiki/Row-_and_column-major_order): `m[j]` is column `j`, and constructors list columns.

/// Returns the cofactor matrix of `m`: the matrix whose entry at row `i`,
/// column `j` is the determinant of `m` with row `i` and column `j` removed,
/// negated when `i + j` is odd.
///
/// For an invertible `m` this equals `determinant(m) * transpose(inverse(m))`,
/// but it is defined for every `m`, including singular ones. Its transpose is
/// the adjugate; see [`adjugate`].
///
/// @family cofactor
/// @variant type=mat2x2f
@must_use public fn cofactor_mat2x2f(m: mat2x2f) -> mat2x2f {
    return mat2x2f(
            vec2f(m[1].y, -m[1].x),
            vec2f(-m[0].y, m[0].x),
        );
}

/// Returns the cofactor matrix of `m`: the matrix whose entry at row `i`,
/// column `j` is the determinant of `m` with row `i` and column `j` removed,
/// negated when `i + j` is odd.
///
/// For an invertible `m` this equals `determinant(m) * transpose(inverse(m))`,
/// but it is defined for every `m`, including singular ones. Its transpose is
/// the adjugate; see [`adjugate`].
///
/// For a linear map `m`, `cofactor(m) * cross(a, b)` equals
/// `cross(m * a, m * b)`, so it maps surface normals consistently with the
/// winding of transformed triangles.
///
/// @family cofactor
/// @variant type=mat3x3f
@must_use public fn cofactor_mat3x3f(m: mat3x3f) -> mat3x3f {
    // Each column of the cofactor matrix is the cross product of the other two
    // columns of `m`, in cyclic order.
    return mat3x3f(
            cross(m[1], m[2]),
            cross(m[2], m[0]),
            cross(m[0], m[1]),
        );
}

/// Returns the cofactor matrix of `m`: the matrix whose entry at row `i`,
/// column `j` is the determinant of `m` with row `i` and column `j` removed,
/// negated when `i + j` is odd.
///
/// For an invertible `m` this equals `determinant(m) * transpose(inverse(m))`,
/// but it is defined for every `m`, including singular ones. Its transpose is
/// the adjugate; see [`adjugate`].
///
/// Requires entries no larger than about 3.8e12 in magnitude, so that
/// every product of 3 entries and its sums stay finite.
///
/// @family cofactor
/// @variant type=mat4x4f
@must_use public fn cofactor_mat4x4f(m: mat4x4f) -> mat4x4f {
    return cofactor_parts_mat4x4f(m).cofactor;
}

// The cofactor matrix of a 4x4 matrix and its determinant, computed together
// because both reuse the same 3D cross products.
struct CofactorParts4 {
    cofactor: mat4x4f,
    determinant: f32,
}

// Returns the cofactor matrix of `m` with its determinant.
//
// Follows Lengyel, "Foundations of Game Engine Development", vol. 1, §1.7.5:
// with columns a, b, c, d split into their xyz parts and w components x, y, z,
// w, the rows of the adjugate are built from s = a × b, t = c × d,
// u = y a - x b, and v = w c - z d. Here they become columns of the cofactor
// matrix.
fn cofactor_parts_mat4x4f(m: mat4x4f) -> CofactorParts4 {
    let a = m[0].xyz;
    let b = m[1].xyz;
    let c = m[2].xyz;
    let d = m[3].xyz;
    let x = m[0].w;
    let y = m[1].w;
    let z = m[2].w;
    let w = m[3].w;

    let s = cross(a, b);
    let t = cross(c, d);
    let u = a * y - b * x;
    let v = c * w - d * z;

    let cofactor = mat4x4f(
            vec4f(cross(b, v) + t * y, -dot(b, t)),
            vec4f(cross(v, a) - t * x, dot(a, t)),
            vec4f(cross(d, u) + s * w, -dot(d, s)),
            vec4f(cross(u, c) - s * z, dot(c, s)),
        );
    return CofactorParts4(cofactor, dot(s, v) + dot(t, u));
}

/// Returns the adjugate of `m`: the transpose of its cofactor matrix.
///
/// `m * adjugate(m)` equals `determinant(m)` times the identity, for every `m`.
/// For an invertible `m`, the adjugate is `determinant(m) * inverse(m)`.
///
/// @family adjugate
/// @variant type=mat2x2f
@must_use public fn adjugate_mat2x2f(m: mat2x2f) -> mat2x2f {
    return transpose(cofactor_mat2x2f(m));
}

/// Returns the adjugate of `m`: the transpose of its cofactor matrix.
///
/// `m * adjugate(m)` equals `determinant(m)` times the identity, for every `m`.
/// For an invertible `m`, the adjugate is `determinant(m) * inverse(m)`.
///
/// @family adjugate
/// @variant type=mat3x3f
@must_use public fn adjugate_mat3x3f(m: mat3x3f) -> mat3x3f {
    return transpose(cofactor_mat3x3f(m));
}

/// Returns the adjugate of `m`: the transpose of its cofactor matrix.
///
/// `m * adjugate(m)` equals `determinant(m)` times the identity, for every `m`.
/// For an invertible `m`, the adjugate is `determinant(m) * inverse(m)`.
///
/// Requires entries no larger than about 3.8e12 in magnitude, so that
/// every product of 3 entries and its sums stay finite.
///
/// @family adjugate
/// @variant type=mat4x4f
@must_use public fn adjugate_mat4x4f(m: mat4x4f) -> mat4x4f {
    return transpose(cofactor_mat4x4f(m));
}

/// Returns the inverse of `m`, so that `m * inverse(m)` is the identity.
///
/// Requires an invertible `m` whose determinant is from 2^-126 to 2^126 in
/// magnitude, so that its reciprocal is a normal `f32`.
/// The result for a singular matrix is not specified. To
/// detect one, check `determinant(m)` first, relative to the scale of the
/// entries.
///
/// The error grows with the condition number of `m`; no bound is promised.
/// Well-conditioned matrices, such as rotations and moderate scales, give
/// results within a few ULP of their largest entry.
///
/// For a rotation, `transpose` gives the inverse more cheaply.
///
/// @family inverse
/// @variant type=mat2x2f
@must_use public fn inverse_mat2x2f(m: mat2x2f) -> mat2x2f {
    return adjugate_mat2x2f(m) * (1.0 / determinant(m));
}

/// Returns the inverse of `m`, so that `m * inverse(m)` is the identity.
///
/// Requires an invertible `m` whose determinant is from 2^-126 to 2^126 in
/// magnitude, so that its reciprocal is a normal `f32`.
/// The result for a singular matrix is not specified. To
/// detect one, check `determinant(m)` first, relative to the scale of the
/// entries.
///
/// Requires entries no larger than about 3.8e12 in magnitude, so that
/// every product of 3 entries and its sums stay finite.
///
/// The error grows with the condition number of `m`; no bound is promised.
/// Well-conditioned matrices, such as rotations and moderate scales, give
/// results within a few ULP of their largest entry.
///
/// For a rotation, `transpose` gives the inverse more cheaply.
///
/// For a symmetric positive definite 3 × 3 system, solve directly with
/// [`positive_definite_solve_3x3`] for better accuracy.
///
/// @family inverse
/// @variant type=mat3x3f
@must_use public fn inverse_mat3x3f(m: mat3x3f) -> mat3x3f {
    let cofactor = cofactor_mat3x3f(m);
    return transpose(cofactor) * (1.0 / dot(m[0], cofactor[0]));
}

/// Returns the inverse of `m`, so that `m * inverse(m)` is the identity.
///
/// Requires an invertible `m` whose determinant is from 2^-126 to 2^126 in
/// magnitude, so that its reciprocal is a normal `f32`.
/// The result for a singular matrix is not specified. To
/// detect one, check `determinant(m)` first, relative to the scale of the
/// entries.
///
/// Requires entries no larger than about 1.9e9 in magnitude, so that
/// every product of 4 entries and its sums stay finite.
///
/// The error grows with the condition number of `m`; no bound is promised.
/// Well-conditioned matrices, such as rotations and moderate scales, give
/// results within a few ULP of their largest entry.
///
/// For a rotation, `transpose` gives the inverse more cheaply.
///
/// @family inverse
/// @variant type=mat4x4f
@must_use public fn inverse_mat4x4f(m: mat4x4f) -> mat4x4f {
    let parts = cofactor_parts_mat4x4f(m);
    return transpose(parts.cofactor) * (1.0 / parts.determinant);
}

/// Returns the outer product of `a` and `b`: the 2×2
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat2x2f
@must_use public fn outer_product_mat2x2f(a: vec2f, b: vec2f) -> mat2x2f {
    return mat2x2f(
            a * b[0],
            a * b[1],
        );
}

/// Returns the outer product of `a` and `b`: the 3×2
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat2x3f
@must_use public fn outer_product_mat2x3f(a: vec3f, b: vec2f) -> mat2x3f {
    return mat2x3f(a * b[0], a * b[1]);
}

/// Returns the outer product of `a` and `b`: the 4×2
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat2x4f
@must_use public fn outer_product_mat2x4f(a: vec4f, b: vec2f) -> mat2x4f {
    return mat2x4f(a * b[0], a * b[1]);
}

/// Returns the outer product of `a` and `b`: the 2×3
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat3x2f
@must_use public fn outer_product_mat3x2f(a: vec2f, b: vec3f) -> mat3x2f {
    return mat3x2f(a * b[0], a * b[1], a * b[2]);
}

/// Returns the outer product of `a` and `b`: the 3×3
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat3x3f
@must_use public fn outer_product_mat3x3f(a: vec3f, b: vec3f) -> mat3x3f {
    return mat3x3f(
            a * b[0],
            a * b[1],
            a * b[2],
        );
}

/// Returns the outer product of `a` and `b`: the 4×3
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat3x4f
@must_use public fn outer_product_mat3x4f(a: vec4f, b: vec3f) -> mat3x4f {
    return mat3x4f(a * b[0], a * b[1], a * b[2]);
}

/// Returns the outer product of `a` and `b`: the 2×4
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat4x2f
@must_use public fn outer_product_mat4x2f(a: vec2f, b: vec4f) -> mat4x2f {
    return mat4x2f(a * b[0], a * b[1], a * b[2], a * b[3]);
}

/// Returns the outer product of `a` and `b`: the 3×4
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat4x3f
@must_use public fn outer_product_mat4x3f(a: vec3f, b: vec4f) -> mat4x3f {
    return mat4x3f(a * b[0], a * b[1], a * b[2], a * b[3]);
}

/// Returns the outer product of `a` and `b`: the 4×4
/// matrix whose entry at row `i`, column `j` is `a[i] * b[j]`.
///
/// Multiplying the result by a vector `v` gives `a * dot(b, v)`.
///
/// @family outer_product
/// @variant type=mat4x4f
@must_use public fn outer_product_mat4x4f(a: vec4f, b: vec4f) -> mat4x4f {
    return mat4x4f(
            a * b[0],
            a * b[1],
            a * b[2],
            a * b[3],
        );
}

/// Returns the cross-product matrix of `v`: the matrix `k` with `k * w` equal
/// to `cross(v, w)` for every `w`.
///
/// The matrix is skew-symmetric: `transpose(k)` is `-k`, so `w * k` equals
/// `cross(w, v)`.
@must_use public fn cross_matrix(v: vec3f) -> mat3x3f {
    return mat3x3f(
            vec3f(0.0, v.z, -v.y),
            vec3f(-v.z, 0.0, v.x),
            vec3f(v.y, -v.x, 0.0),
        );
}

// The distance of either root from the nearer diagonal. Rationalize
// sqrt(d² + xy²) - d to preserve small shifts for unequal diagonals.
fn eigen_shift(gap: f32, xy: f32) -> f32 {
    if xy == 0.0 {
        return 0.0;
    }
    let d = 0.5 * gap;
    let square = xy * xy;
    return square / (sqrt(d * d + square) + d);
}

/// Returns the eigenvalues of a real symmetric 2 × 2 matrix in ascending order.
/// Pass `(xx, xy, yy)`, with the shared off-diagonal entry in the middle,
/// as returned by [`central_hessian_2d`](nibe_gpu::diff::stencil::central_hessian_2d).
/// Use [`symmetric_eigen_2x2`] when you also need directions.
///
/// Near a singular matrix, rounding on the scale of the entries can obscure
/// the sign of the smaller eigenvalue in magnitude.
@must_use public fn symmetric_eigenvalues_2x2(m: vec3f) -> vec2f {
    let diagonal = vec2f(min(m.x, m.z), max(m.x, m.z));
    let shift = eigen_shift(diagonal.y - diagonal.x, m.y);
    return diagonal + vec2f(-shift, shift);
}

/// Eigenvalues and orthonormal axes of a real symmetric 2 × 2 matrix.
public struct SymmetricEigen2x2 {
    /// Eigenvalues in ascending order.
    values: vec2f,

    /// Unit eigenvectors in matching columns. The second is the first
    /// rotated counterclockwise by a quarter turn.
    vectors: mat2x2f,
}

/// Returns the eigendecomposition of the symmetric matrix `(xx, xy, yy)`.
/// Column zero points along the minimum of the quadratic form on the unit
/// circle. For equal diagonals and zero `xy`, the basis is the identity.
///
/// Treat directions as unoriented axes. Small perturbations can rotate
/// them substantially near a repeated eigenvalue. The rounding limits of
/// [`symmetric_eigenvalues_2x2`] also apply here.
@must_use public fn symmetric_eigen_2x2(m: vec3f) -> SymmetricEigen2x2 {
    let diagonal = vec2f(min(m.x, m.z), max(m.x, m.z));
    let gap = diagonal.y - diagonal.x;
    let shift = eigen_shift(gap, m.y);
    let values = diagonal + vec2f(-shift, shift);
    var axis = vec2f(1, 0);
    if m.y != 0.0 {
        // Use the longer row of M - lambda_min I. Form its diagonal
        // from the gap so a common offset cannot erase the shift.
        axis = normalize(vec2f(gap + shift, -m.y));
    }
    if m.x > m.z {
        axis = axis.yx;
    }
    return SymmetricEigen2x2(
            values,
            mat2x2f(
                axis,
                vec2f(-axis.y, axis.x),
            ),
        );
}

/// Returns `vᵀ M v` for a symmetric matrix `m = (xx, xy, yy)`.
/// With a Hessian and a unit vector this gives the second derivative
/// along that direction. Scaling `v` by a factor scales the result by
/// its square. Products and sums must stay finite.
@must_use public fn symmetric_quadratic_form_2x2(m: vec3f, v: vec2f) -> f32 {
    return dot(v, vec2f(dot(m.xy, v), dot(m.yz, v)));
}

/// Returns the solution `x` of `m * x = b` for a symmetric [positive
/// definite](https://en.wikipedia.org/wiki/Definite_matrix) 3 × 3 matrix `m`.
///
/// Use this for a Newton step or a least-squares fit. When `m` stretches some
/// directions much more than others, [`inverse`] can lose every digit. Solving
/// directly improves accuracy.
///
/// Only the diagonal and lower triangle matter. Supply `m[0]`, `m[1].yz` and
/// `m[2].z`.
///
/// Divide the largest eigenvalue of `m` by the smallest to estimate sensitivity
/// to rounding. The error length divided by the length of `x` is about 1e-7
/// times this ratio, often much less. This estimate applies for ratios up to
/// about 1e6 when the eigenvalues and the length of `b` lie between 2^-30 and
/// 2^30. A zero `b` returns zero.
///
/// Positive definiteness requires every eigenvalue to be positive. Otherwise
/// the result is unspecified and can be wrong, extremely large or nonfinite.
@must_use public fn positive_definite_solve_3x3(m: mat3x3f, b: vec3f) -> vec3f {
    // Factor `m` as L D Lᵀ with a lower triangular L whose diagonal entries are
    // 1. Keep each pivot in D above its diagonal entry's rounding error so
    // rounding cannot make it zero or negative.
    let smallest = vec3f(m[0].x, m[1].y, m[2].z) * 1.1920929e-7;
    let l10 = m[0].y / m[0].x;
    let l20 = m[0].z / m[0].x;
    let d1 = max(m[1].y - l10 * m[0].y, smallest.y);
    let rest = m[1].z - l10 * m[0].z;
    let l21 = rest / d1;
    let d2 = max(m[2].z - l20 * m[0].z - l21 * rest, smallest.z);

    // Solve L y = b from top to bottom, then D Lᵀ x = y from bottom to top.
    let y1 = b.y - l10 * b.x;
    let y2 = b.z - l20 * b.x - l21 * y1;
    let x2 = y2 / d2;
    let x1 = y1 / d1 - l21 * x2;
    return vec3f(b.x / m[0].x - l10 * x1 - l20 * x2, x1, x2);
}
