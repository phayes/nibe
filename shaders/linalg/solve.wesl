// Generated from src/shaders/linalg/solve.wesl.j2. Do not edit.
//! Direct solvers for small [systems of linear equations](https://en.wikipedia.org/wiki/System_of_linear_equations):
//! given a matrix `m` and a vector `b`, find the `x` for which `m * x = b`.
//!
//! Use [`solve`] for any invertible matrix. When the matrix is symmetric and
//! [positive definite](https://en.wikipedia.org/wiki/Definite_matrix), as in a
//! least-squares fit or a Newton step towards a minimum, the
//! `positive_definite_solve` functions do less work. The 3 × 3 version is
//! [`positive_definite_solve_3x3`](nibe_gpu::linalg::matrix::positive_definite_solve_3x3).
//!
//! For 3 × 3 and 4 × 4 systems, solving is more accurate than multiplying `b` by
//! the [`inverse`](nibe_gpu::linalg::matrix::inverse) of `m`. If you need to
//! solve for many vectors with one matrix, and it doesn't stretch some
//! directions much more than others, computing the inverse once can be cheaper.
//!
//! Matrices are [column-major](https://en.wikipedia.org/wiki/Row-_and_column-major_order):
//! `m[j]` is column `j`, which holds the coefficients of `x[j]`.

import nibe_gpu::math::vector::cross_2d;

// The 3x3 and 4x4 solvers use Gaussian elimination. Each step picks one equation,
// uses it to remove the first unknown from the others, and passes the smaller
// system to the next solver down. Rows hold an equation's coefficients followed
// by its right side.
//
// Each step picks the equation whose first coefficient is largest relative to
// the largest coefficient the equation started with. `inverse_scale` carries
// the reciprocals of those starting sizes. Comparing relative sizes makes the
// choice, and so the accuracy, independent of the units of each equation.
//
// The 2x2 solver uses determinants instead (Cramer's rule). Its error doesn't
// depend on the units of the equations or the unknowns. Ending the larger
// eliminations the same way would lose accuracy, so they use `solve_rows_2`.

// Solves two equations in two unknowns.
fn solve_rows_2(r0: vec3f, r1: vec3f, inverse_scale: vec2f) -> vec2f {
    // Choose the pivot row.
    let size = abs(vec2f(r0.x, r1.x)) * inverse_scale;
    let swap = size.y > size.x;
    let pivot = select(r0, r1, swap);
    let other = select(r1, r0, swap);

    // Remove the first unknown, then substitute back.
    let reduced = other.yz - (other.x / pivot.x) * pivot.yz;
    let x1 = reduced.y / reduced.x;
    return vec2f((pivot.z - pivot.y * x1) / pivot.x, x1);
}

// Solves three equations in three unknowns.
fn solve_rows_3(r0: vec4f, r1: vec4f, r2: vec4f, inverse_scale: vec3f) -> vec3f {
    // Choose the pivot row and put row 0 in its place.
    let size = abs(vec3f(r0.x, r1.x, r2.x)) * inverse_scale;
    var pivot = r0;
    var a = r1;
    var b = r2;
    var rest_scale = inverse_scale.yz;
    if size.y > size.x && size.y >= size.z {
        pivot = r1;
        a = r0;
        rest_scale.x = inverse_scale.x;
    } else if size.z > size.x {
        pivot = r2;
        b = r0;
        rest_scale.y = inverse_scale.x;
    }

    // Remove the first unknown, solve for the others, then substitute back.
    let rest = solve_rows_2(
            a.yzw - (a.x / pivot.x) * pivot.yzw,
            b.yzw - (b.x / pivot.x) * pivot.yzw,
            rest_scale,
        );
    return vec3f((pivot.w - dot(pivot.yz, rest)) / pivot.x, rest);
}

/// Returns the solution `x` of `m * x = b` for an invertible matrix `m`.
///
/// Divide the largest [singular value](https://en.wikipedia.org/wiki/Singular_value)
/// of `m` by the smallest to estimate sensitivity to rounding.
/// The error length divided by the length of `x` is at most about 3e-7 times
/// this ratio.
/// This applies for ratios up to about 1e6 when the nonzero entries of `m` and
/// `b` lie between 2^-30 and 2^30 in magnitude. A zero `b` returns zero.
///
/// Multiplying an equation, meaning a row of `m` and the matching component of
/// `b`, by a constant does not reduce accuracy, so equations can use different
/// units.
///
/// The unknowns can use different units too: multiplying a column of `m` by a
/// constant does not reduce the accuracy of either component of `x`.
///
/// When `m` is nearly singular, `m * x` can differ from `b` by much more than
/// rounding, even though `x` meets the bound above.
///
/// For a singular `m` the result is unspecified and can be wrong, extremely
/// large or nonfinite. The same holds for an `m` so close to singular that
/// rounding hides the difference. A finite result or a nonzero determinant does
/// not show that `m` was invertible.
///
/// @family solve
/// @variant type=mat2x2f
@must_use public fn solve_mat2x2f(m: mat2x2f, b: vec2f) -> vec2f {
    // `cross_2d` of two columns is their determinant. WGSL gives its own
    // `determinant` no useful error limit.
    let numerators = vec2f(cross_2d(b, m[1]), cross_2d(m[0], b));
    return numerators / cross_2d(m[0], m[1]);
}

/// Returns the solution `x` of `m * x = b` for an invertible matrix `m`.
///
/// Divide the largest [singular value](https://en.wikipedia.org/wiki/Singular_value)
/// of `m` by the smallest to estimate sensitivity to rounding.
/// The error length divided by the length of `x` is at most about 1e-7 times
/// this ratio for ratios above 100, and 4e-7 times it for smaller ones.
/// This applies for ratios up to about 1e6 when the nonzero entries of `m` and
/// `b` lie between 2^-30 and 2^30 in magnitude. A zero `b` returns zero.
///
/// Multiplying an equation, meaning a row of `m` and the matching component of
/// `b`, by a constant does not reduce accuracy, so equations can use different
/// units.
///
/// Very different units between unknowns can cost about two digits. This can
/// happen when the columns of `m` differ in size by a factor of thousands or
/// more. To avoid it, rescale the unknowns: multiply each column `m[j]` by a
/// constant that brings the columns to similar sizes, solve, then multiply
/// `x[j]` by the same constant.
///
/// For a singular `m` the result is unspecified and can be wrong, extremely
/// large or nonfinite. The same holds for an `m` so close to singular that
/// rounding hides the difference. A finite result or a nonzero determinant does
/// not show that `m` was invertible.
///
/// @family solve
/// @variant type=mat3x3f
@must_use public fn solve_mat3x3f(m: mat3x3f, b: vec3f) -> vec3f {
    let rows = transpose(m);
    let largest = max(max(abs(m[0]), abs(m[1])), abs(m[2]));
    return solve_rows_3(
            vec4f(rows[0], b.x),
            vec4f(rows[1], b.y),
            vec4f(rows[2], b.z),
            1.0 / largest,
        );
}

/// Returns the solution `x` of `m * x = b` for an invertible matrix `m`.
///
/// Divide the largest [singular value](https://en.wikipedia.org/wiki/Singular_value)
/// of `m` by the smallest to estimate sensitivity to rounding.
/// The error length divided by the length of `x` is at most about 1e-7 times
/// this ratio for ratios above 100, and 4e-7 times it for smaller ones.
/// This applies for ratios up to about 1e6 when the nonzero entries of `m` and
/// `b` lie between 2^-30 and 2^30 in magnitude. A zero `b` returns zero.
///
/// Multiplying an equation, meaning a row of `m` and the matching component of
/// `b`, by a constant does not reduce accuracy, so equations can use different
/// units.
///
/// Very different units between unknowns can cost about two digits. This can
/// happen when the columns of `m` differ in size by a factor of thousands or
/// more. To avoid it, rescale the unknowns: multiply each column `m[j]` by a
/// constant that brings the columns to similar sizes, solve, then multiply
/// `x[j]` by the same constant.
///
/// For a singular `m` the result is unspecified and can be wrong, extremely
/// large or nonfinite. The same holds for an `m` so close to singular that
/// rounding hides the difference. A finite result or a nonzero determinant does
/// not show that `m` was invertible.
///
/// @family solve
/// @variant type=mat4x4f
@must_use public fn solve_mat4x4f(m: mat4x4f, b: vec4f) -> vec4f {
    let rows = transpose(m);
    let largest = max(max(abs(m[0]), abs(m[1])), max(abs(m[2]), abs(m[3])));
    let inverse_scale = 1.0 / largest;

    // Choose the pivot row and put row 0 in its place.
    let size = abs(m[0]) * inverse_scale;
    var pivot = rows[0];
    var pivot_b = b.x;
    var r1 = rows[1];
    var r2 = rows[2];
    var r3 = rows[3];
    var rest_b = b.yzw;
    var rest_scale = inverse_scale.yzw;
    if size.y > size.x && size.y >= max(size.z, size.w) {
        pivot = rows[1];
        pivot_b = b.y;
        r1 = rows[0];
        rest_b.x = b.x;
        rest_scale.x = inverse_scale.x;
    } else if size.z > size.x && size.z >= size.w {
        pivot = rows[2];
        pivot_b = b.z;
        r2 = rows[0];
        rest_b.y = b.x;
        rest_scale.y = inverse_scale.x;
    } else if size.w > size.x {
        pivot = rows[3];
        pivot_b = b.w;
        r3 = rows[0];
        rest_b.z = b.x;
        rest_scale.z = inverse_scale.x;
    }

    // Remove the first unknown, solve for the others, then substitute back.
    let factor = vec3f(r1.x, r2.x, r3.x) / pivot.x;
    let reduced_b = rest_b - factor * pivot_b;
    let rest = solve_rows_3(
            vec4f(r1.yzw - factor.x * pivot.yzw, reduced_b.x),
            vec4f(r2.yzw - factor.y * pivot.yzw, reduced_b.y),
            vec4f(r3.yzw - factor.z * pivot.yzw, reduced_b.z),
            rest_scale,
        );
    return vec4f((pivot_b - dot(pivot.yzw, rest)) / pivot.x, rest);
}

// The positive definite solvers factor the matrix as L D Lᵀ, with a lower
// triangular L whose diagonal entries are 1. As in `positive_definite_solve_3x3`,
// each pivot in D stays above its diagonal entry's rounding error, so rounding
// cannot make it zero or negative.
const smallest_pivot_ratio = 1.1920929e-7;

/// Returns the solution `x` of `m * x = b` for a symmetric [positive
/// definite](https://en.wikipedia.org/wiki/Definite_matrix) 2 × 2 matrix.
///
/// Pass the matrix as `(xx, xy, yy)`, with the shared off-diagonal entry in the
/// middle, as returned by [`central_hessian_2d`](nibe_gpu::diff::stencil::central_hessian_2d).
///
/// Divide the largest eigenvalue of `m` by the smallest to estimate sensitivity
/// to rounding. The error length divided by the length of `x` is at most about
/// 3e-7 times this ratio. This applies for ratios up to about 1e6 when the
/// eigenvalues and the length of `b` lie between 2^-30 and 2^30. A zero `b`
/// returns zero.
///
/// Positive definiteness requires every eigenvalue to be positive. Otherwise
/// the result is unspecified and can be wrong, extremely large or nonfinite.
/// [`symmetric_eigenvalues_2x2`](nibe_gpu::linalg::matrix::symmetric_eigenvalues_2x2)
/// returns the eigenvalues. For a matrix that may have negative ones, use
/// [`solve_mat2x2f`].
@must_use public fn positive_definite_solve_2x2(m: vec3f, b: vec2f) -> vec2f {
    let l = m.y / m.x;
    let d1 = max(m.z - l * m.y, m.z * smallest_pivot_ratio);
    let x1 = (b.y - l * b.x) / d1;
    return vec2f(b.x / m.x - l * x1, x1);
}

/// Returns the solution `x` of `m * x = b` for a symmetric [positive
/// definite](https://en.wikipedia.org/wiki/Definite_matrix) 4 × 4 matrix `m`.
///
/// Only the diagonal and lower triangle matter. Supply `m[0]`, `m[1].yzw`,
/// `m[2].zw` and `m[3].w`.
///
/// Divide the largest eigenvalue of `m` by the smallest to estimate sensitivity
/// to rounding. The error length divided by the length of `x` is at most about
/// 3e-7 times this ratio. This applies for ratios up to about 1e6 when the
/// eigenvalues and the length of `b` lie between 2^-30 and 2^30. A zero `b`
/// returns zero.
///
/// Positive definiteness requires every eigenvalue to be positive. Otherwise
/// the result is unspecified and can be wrong, extremely large or nonfinite.
/// For a symmetric matrix that may have negative eigenvalues, use
/// [`solve_mat4x4f`], which reads the whole matrix.
@must_use public fn positive_definite_solve_4x4(m: mat4x4f, b: vec4f) -> vec4f {
    let smallest = vec4f(m[0].x, m[1].y, m[2].z, m[3].w) * smallest_pivot_ratio;

    // Factor one column at a time. `cj` is column j with the earlier columns'
    // contributions removed, from the diagonal down, and `lj` is the part of
    // L's column j below the diagonal.
    let c0 = m[0];
    let l0 = c0.yzw / c0.x;
    let c1 = m[1].yzw - c0.y * l0;
    let d1 = max(c1.x, smallest.y);
    let l1 = c1.yz / d1;
    let c2 = m[2].zw - c0.z * l0.yz - c1.y * l1;
    let d2 = max(c2.x, smallest.z);
    let l2 = c2.y / d2;
    let d3 = max(m[3].w - c0.w * l0.z - c1.z * l1.y - c2.y * l2, smallest.w);

    // Solve L y = b from top to bottom. The first component of y is `b.x`.
    let after0 = b.yzw - l0 * b.x;
    let y1 = after0.x;
    let after1 = after0.yz - l1 * y1;
    let y2 = after1.x;
    let y3 = after1.y - l2 * y2;

    // Solve D Lᵀ x = y from bottom to top.
    let x3 = y3 / d3;
    let x2 = y2 / d2 - l2 * x3;
    let x1 = y1 / d1 - dot(l1, vec2f(x2, x3));
    let x0 = b.x / c0.x - dot(l0, vec3f(x1, x2, x3));
    return vec4f(x0, x1, x2, x3);
}
