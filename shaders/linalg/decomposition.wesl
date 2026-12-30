// Generated from src/shaders/linalg/decomposition.wesl.j2. Do not edit.
//! Factor small matrices into rotations and simpler matrices.
//!
//! - [`symmetric_eigen_3x3`] finds the [principal axes](https://en.wikipedia.org/wiki/Eigendecomposition_of_a_matrix) of a symmetric matrix,
//!   such as a covariance, inertia or Hessian matrix. For 2 × 2 matrices, use
//!   [`symmetric_eigen_2x2`](nibe_gpu::linalg::matrix::symmetric_eigen_2x2).
//! - [`svd`] splits any matrix into a rotation, a scale along each axis and
//!   another rotation: its [singular value decomposition](https://en.wikipedia.org/wiki/Singular_value_decomposition).
//! - [`polar`] splits any matrix into [one rotation and a symmetric stretch](https://en.wikipedia.org/wiki/Polar_decomposition).
//!   The rotation is the one nearest to the matrix, as shape matching needs.
//! - [`qr`] splits any matrix into [a rotation and an upper triangular matrix](https://en.wikipedia.org/wiki/QR_decomposition).
//!
//! ### Reflections
//!
//! Every orthogonal matrix returned here is a rotation: its determinant is `1`,
//! never `-1`. When the input mirrors space, so that its determinant is
//! negative, the sign appears in the other factor: in the last singular value,
//! in one eigenvalue of the stretch, or in the last diagonal entry of `r`.
//!
//! Many other libraries keep singular values nonnegative and return a reflection
//! instead. To convert, negate the last singular value and the last column of
//! `u` when that value is negative.
//!
//! ### Singular matrices
//!
//! Singular matrices and the zero matrix are valid inputs. Their factors are
//! not unique, but the results are still rotations whose product with the other
//! factor gives the input. The zero matrix gives identity rotations.

import nibe_gpu::transforms::rotation::rotation_matrix_from_to;

// Both iterative functions use Jacobi rotations: each turns one pair of axes
// until the pair is uncoupled, and repeated sweeps over the three pairs converge
// quadratically. Four sweeps settled every matrix in a CPU sweep of 3.6 million
// ordinary and difficult ones, so this limit leaves a margin.
const max_sweeps = 6u;

// Couplings of a matrix scaled to a largest entry in [1, 2) that are at most
// 2^-40 are treated as zero.
const min_coupling = 9.094947017729282e-13;

// Columns count as perpendicular when the cosine of their angle is at most 2^-21,
// just above the rounding error of the dot product.
const max_column_cosine = 4.76837158203125e-7;

// Columns also count as perpendicular when the shorter one reaches at most 2^-25
// along the other. This stops the search when a column holds only rounding error.
const max_column_overlap = 2.9802322387695312e-8;

// The square of 2^-22. Lengths below 2^-22 of the matrix's scale are rounding
// error, so they do not define a direction.
const min_direction_squared = 5.684341886080802e-14;

// Returns a power of two in `x` and its reciprocal in `y`. Multiplying a
// supported positive `largest` by `x` puts it in [1, 2) without rounding. Both
// factors stay finite even when `largest` is zero.
fn unit_scale(largest: f32) -> vec2f {
    let exponent = clamp(bitcast<u32>(largest) & 0x7f800000u, 0x00800000u, 0x7e800000u);
    return vec2f(bitcast<f32>(0x7f000000u - exponent), bitcast<f32>(exponent));
}

// Returns the cosine, sine and tangent of the smaller angle that uncouples two
// axes. `gap` is the second diagonal entry minus the first, and `coupling` is
// the entry they share, which must be nonzero.
//
// Dividing by the larger part first keeps the squares in range.
fn uncoupling_turn(gap: f32, coupling: f32) -> vec3f {
    let larger = max(abs(gap), 2.0 * abs(coupling));
    let a = abs(gap) / larger;
    let b = 2.0 * coupling / larger;
    let t = select(b, -b, gap < 0.0) / (a + sqrt(a * a + b * b));
    let c = inverseSqrt(1.0 + t * t);
    return vec3f(c, t * c, t);
}

// Returns a unit vector perpendicular to the unit vector `axis`, on the side of
// `toward`. The second projection removes what cancellation leaves of `axis`.
fn unit_perpendicular(axis: vec3f, toward: vec3f) -> vec3f {
    let once = normalize(toward - axis * dot(axis, toward));
    return normalize(once - axis * dot(axis, once));
}

/// Eigenvalues and orthonormal axes of a real symmetric 3 × 3 matrix.
public struct SymmetricEigen3x3 {
    /// Eigenvalues in ascending order.
    values: vec3f,

    /// Unit eigenvectors in matching columns. The matrix is a rotation.
    vectors: mat3x3f,
}

/// Returns the eigenvalues and eigenvectors of a real symmetric 3 × 3 matrix.
///
/// Column zero of `vectors` points along the minimum of the quadratic form
/// `dot(v, m * v)` over unit vectors `v`, and column two along its maximum.
///
/// Only the diagonal and lower triangle matter. Supply `m[0]`, `m[1].yz` and
/// `m[2].z`.
///
/// Each eigenvalue is within about 2^-19 times the largest eigenvalue magnitude
/// of its exact value. An eigenvalue much smaller than the largest can therefore
/// lose its digits and its sign. `vectors` is orthonormal to about 2^-19.
///
/// Treat directions as unoriented axes. When two eigenvalues are equal, any
/// perpendicular pair in their plane is valid, and one is returned. When they
/// are nearly equal, tiny changes to `m` can turn the pair by a large angle.
@must_use public fn symmetric_eigen_3x3(m: mat3x3f) -> SymmetricEigen3x3 {
    // Subtract the middle diagonal entry, so that a large common offset cannot
    // hide small differences, then scale to a largest entry near 1.
    let diagonal = vec3f(m[0].x, m[1].y, m[2].z);
    let offset = max(min(diagonal.x, diagonal.y), min(max(diagonal.x, diagonal.y), diagonal.z));
    let size = max(abs(diagonal - offset), abs(vec3f(m[1].z, m[0].z, m[0].y)));
    let scale = unit_scale(max(size.x, max(size.y, size.z)));

    // `off[k]` couples the two axes other than `k`.
    var d = (diagonal - offset) * scale.x;
    var off = vec3f(m[1].z, m[0].z, m[0].y) * scale.x;
    var v = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );

    for(var sweep = 0u; sweep < max_sweeps; sweep++) {
        if all(abs(off) <= vec3f(min_coupling)) {
            break;
        }

        // Uncouple axes 0 and 1.
        if abs(off[2]) > min_coupling {
            let turn = uncoupling_turn(d[1] - d[0], off[2]);
            let shift = turn.z * off[2];
            d[0] -= shift;
            d[1] += shift;
            let off_p = off[0];
            let off_q = off[1];
            off[2] = 0.0;
            off[1] = turn.x * off_q - turn.y * off_p;
            off[0] = turn.y * off_q + turn.x * off_p;
            let v_p = v[0];
            v[0] = turn.x * v_p - turn.y * v[1];
            v[1] = turn.y * v_p + turn.x * v[1];
        }

        // Uncouple axes 0 and 2.
        if abs(off[1]) > min_coupling {
            let turn = uncoupling_turn(d[2] - d[0], off[1]);
            let shift = turn.z * off[1];
            d[0] -= shift;
            d[2] += shift;
            let off_p = off[0];
            let off_q = off[2];
            off[1] = 0.0;
            off[2] = turn.x * off_q - turn.y * off_p;
            off[0] = turn.y * off_q + turn.x * off_p;
            let v_p = v[0];
            v[0] = turn.x * v_p - turn.y * v[2];
            v[2] = turn.y * v_p + turn.x * v[2];
        }

        // Uncouple axes 1 and 2.
        if abs(off[0]) > min_coupling {
            let turn = uncoupling_turn(d[2] - d[1], off[0]);
            let shift = turn.z * off[0];
            d[1] -= shift;
            d[2] += shift;
            let off_p = off[1];
            let off_q = off[2];
            off[0] = 0.0;
            off[2] = turn.x * off_q - turn.y * off_p;
            off[1] = turn.y * off_q + turn.x * off_p;
            let v_p = v[1];
            v[1] = turn.x * v_p - turn.y * v[2];
            v[2] = turn.y * v_p + turn.x * v[2];
        }
    }

    // Sort axes 0 and 1. Negating one column keeps `v` a rotation.
    if d[0] > d[1] {
        let d_p = d[0];
        d[0] = d[1];
        d[1] = d_p;
        let v_p = v[0];
        v[0] = v[1];
        v[1] = -v_p;
    }

    // Sort axes 0 and 2. Negating one column keeps `v` a rotation.
    if d[0] > d[2] {
        let d_p = d[0];
        d[0] = d[2];
        d[2] = d_p;
        let v_p = v[0];
        v[0] = v[2];
        v[2] = -v_p;
    }

    // Sort axes 1 and 2. Negating one column keeps `v` a rotation.
    if d[1] > d[2] {
        let d_p = d[1];
        d[1] = d[2];
        d[2] = d_p;
        let v_p = v[1];
        v[1] = v[2];
        v[2] = -v_p;
    }

    return SymmetricEigen3x3(offset + d * scale.y, v);
}

/// A singular value decomposition: two rotations and the scale between them.
///
/// The original matrix is `u * s * transpose(v)`, where `s` is the diagonal
/// matrix of `values`.
/// @family Svd
/// @variant type=mat2x2f
public struct Svd_mat2x2f {
    /// Rotation whose columns are the directions that `v`'s columns map to.
    u: mat2x2f,

    /// Singular values in descending order of magnitude. Only the last can be
    /// negative, and it is when the original matrix mirrors space. When the last
    /// value is close to zero compared with the first, rounding can decide its sign.
    values: vec2f,

    /// Rotation whose columns are the input directions that stay perpendicular.
    v: mat2x2f,
}

/// A singular value decomposition: two rotations and the scale between them.
///
/// The original matrix is `u * s * transpose(v)`, where `s` is the diagonal
/// matrix of `values`.
/// @family Svd
/// @variant type=mat3x3f
public struct Svd_mat3x3f {
    /// Rotation whose columns are the directions that `v`'s columns map to.
    u: mat3x3f,

    /// Singular values in descending order of magnitude. Only the last can be
    /// negative, and it is when the original matrix mirrors space. When the last
    /// value is close to zero compared with the first, rounding can decide its sign.
    values: vec3f,

    /// Rotation whose columns are the input directions that stay perpendicular.
    v: mat3x3f,
}

/// Returns the singular value decomposition of `m`: rotations `u` and `v` and
/// scales `values` with `m = u * s * transpose(v)`, where `s` is the diagonal
/// matrix of `values`.
///
/// Read it as three steps applied to a vector: turn by `transpose(v)`, scale each
/// axis by its singular value, then turn by `u`. The magnitude of the first value
/// is the most that `m` stretches any vector, and that of the last is the least.
///
/// The product of the factors matches every entry of `m` to within about 2^-19
/// times the largest singular value, and each singular value has the same error
/// bound. A value much smaller than the largest can therefore lose its digits.
/// If the last value is within this error of zero, its sign is unreliable, so
/// don't use it to tell whether `m` mirrors space.
///
/// `u` and `v` are orthonormal to about 2^-19.
///
/// Negating both columns of `u` and both columns of `v` gives another valid
/// result. Negating only one matching pair of columns also keeps the product,
/// but turns both rotations into reflections.
///
/// There are more valid choices when singular values are zero or share a
/// magnitude, and one of them is returned. When values are nearly equal,
/// tiny changes to `m` can turn `u` and `v` by a large angle, but the product
/// `u * transpose(v)` can stay stable. Use [`polar`] when that is all you need.
///
/// @family svd
/// @variant type=mat2x2f
@must_use public fn svd_mat2x2f(m: mat2x2f) -> Svd_mat2x2f {
    // Scale to a largest entry near 1 to keep squared lengths in range.

    let size = max(abs(m[0]), abs(m[1]));
    let scale = unit_scale(max(size.x, size.y));

    var b = m * scale.x;
    var v = mat2x2f(
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
        );

    // One-sided Jacobi: turn pairs of columns until all are perpendicular. Then
    // `b` is `m * v`, and its column lengths are the singular values. Working on
    // the columns keeps the accuracy that forming `transpose(m) * m` would lose.

    {
        let along_p = dot(b[0], b[0]);
        let along_q = dot(b[1], b[1]);
        let coupling = dot(b[0], b[1]);
        let longer = sqrt(max(along_p, along_q));
        let shorter = sqrt(min(along_p, along_q));
        if abs(coupling) > longer * max(max_column_cosine * shorter, max_column_overlap) {
            let turn = uncoupling_turn(along_q - along_p, coupling);
            let b_p = b[0];
            b[0] = turn.x * b_p - turn.y * b[1];
            b[1] = turn.y * b_p + turn.x * b[1];
            let v_p = v[0];
            v[0] = turn.x * v_p - turn.y * v[1];
            v[1] = turn.y * v_p + turn.x * v[1];
        }
    }

    if dot(b[0], b[0]) < dot(b[1], b[1]) {
        let b_p = b[0];
        b[0] = b[1];
        b[1] = -b_p;
        let v_p = v[0];
        v[0] = v[1];
        v[1] = -v_p;
    }

    // Build `u` as a rotation from the longest columns, then measure the columns
    // along it. The last value takes the sign that the rotation leaves over.
    // Clamping keeps rounding from breaking the order.
    let longest = length(b[0]);

    var u0 = vec2f(1.0, 0.0);
    if longest > 0.0 {
        u0 = normalize(b[0]);
    }
    let u1 = vec2f(-u0.y, u0.x);
    let last = clamp(dot(u1, b[1]), -longest, longest);
    return Svd_mat2x2f(
            mat2x2f(
                u0,
                u1,
            ),
            vec2f(longest, last) * scale.y,
            v,
        );
}

/// Returns the singular value decomposition of `m`: rotations `u` and `v` and
/// scales `values` with `m = u * s * transpose(v)`, where `s` is the diagonal
/// matrix of `values`.
///
/// Read it as three steps applied to a vector: turn by `transpose(v)`, scale each
/// axis by its singular value, then turn by `u`. The magnitude of the first value
/// is the most that `m` stretches any vector, and that of the last is the least.
///
/// The product of the factors matches every entry of `m` to within about 2^-19
/// times the largest singular value, and each singular value has the same error
/// bound. A value much smaller than the largest can therefore lose its digits.
/// If the last value is within this error of zero, its sign is unreliable, so
/// don't use it to tell whether `m` mirrors space.
///
/// `u` and `v` are orthonormal to about 2^-19.
///
/// Negating the same two columns in both `u` and `v` gives another valid result.
/// Negating one or all three matching pairs also keeps the product, but turns
/// both rotations into reflections.
///
/// There are more valid choices when singular values are zero or share a
/// magnitude, and one of them is returned. When values are nearly equal,
/// tiny changes to `m` can turn `u` and `v` by a large angle, but the product
/// `u * transpose(v)` can stay stable. Use [`polar`] when that is all you need.
///
/// When the second singular value is below about 2^-22 of the first, `u` is `v`
/// followed by the smallest turn that takes `v[0]` to `u[0]`.
///
/// @family svd
/// @variant type=mat3x3f
@must_use public fn svd_mat3x3f(m: mat3x3f) -> Svd_mat3x3f {
    // Scale to a largest entry near 1 to keep squared lengths in range.

    let size = max(abs(m[0]), max(abs(m[1]), abs(m[2])));
    let scale = unit_scale(max(size.x, max(size.y, size.z)));

    var b = m * scale.x;
    var v = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );

    // One-sided Jacobi: turn pairs of columns until all are perpendicular. Then
    // `b` is `m * v`, and its column lengths are the singular values. Working on
    // the columns keeps the accuracy that forming `transpose(m) * m` would lose.

    for(var sweep = 0u; sweep < max_sweeps; sweep++) {
        var turned = false;

        {
            let along_p = dot(b[0], b[0]);
            let along_q = dot(b[1], b[1]);
            let coupling = dot(b[0], b[1]);
            let longer = sqrt(max(along_p, along_q));
            let shorter = sqrt(min(along_p, along_q));
            if abs(coupling) > longer * max(max_column_cosine * shorter, max_column_overlap) {
                let turn = uncoupling_turn(along_q - along_p, coupling);
                let b_p = b[0];
                b[0] = turn.x * b_p - turn.y * b[1];
                b[1] = turn.y * b_p + turn.x * b[1];
                let v_p = v[0];
                v[0] = turn.x * v_p - turn.y * v[1];
                v[1] = turn.y * v_p + turn.x * v[1];
                turned = true;
            }
        }

        {
            let along_p = dot(b[0], b[0]);
            let along_q = dot(b[2], b[2]);
            let coupling = dot(b[0], b[2]);
            let longer = sqrt(max(along_p, along_q));
            let shorter = sqrt(min(along_p, along_q));
            if abs(coupling) > longer * max(max_column_cosine * shorter, max_column_overlap) {
                let turn = uncoupling_turn(along_q - along_p, coupling);
                let b_p = b[0];
                b[0] = turn.x * b_p - turn.y * b[2];
                b[2] = turn.y * b_p + turn.x * b[2];
                let v_p = v[0];
                v[0] = turn.x * v_p - turn.y * v[2];
                v[2] = turn.y * v_p + turn.x * v[2];
                turned = true;
            }
        }

        {
            let along_p = dot(b[1], b[1]);
            let along_q = dot(b[2], b[2]);
            let coupling = dot(b[1], b[2]);
            let longer = sqrt(max(along_p, along_q));
            let shorter = sqrt(min(along_p, along_q));
            if abs(coupling) > longer * max(max_column_cosine * shorter, max_column_overlap) {
                let turn = uncoupling_turn(along_q - along_p, coupling);
                let b_p = b[1];
                b[1] = turn.x * b_p - turn.y * b[2];
                b[2] = turn.y * b_p + turn.x * b[2];
                let v_p = v[1];
                v[1] = turn.x * v_p - turn.y * v[2];
                v[2] = turn.y * v_p + turn.x * v[2];
                turned = true;
            }
        }

        if !turned {
            break;
        }
    }

    if dot(b[0], b[0]) < dot(b[1], b[1]) {
        let b_p = b[0];
        b[0] = b[1];
        b[1] = -b_p;
        let v_p = v[0];
        v[0] = v[1];
        v[1] = -v_p;
    }

    if dot(b[0], b[0]) < dot(b[2], b[2]) {
        let b_p = b[0];
        b[0] = b[2];
        b[2] = -b_p;
        let v_p = v[0];
        v[0] = v[2];
        v[2] = -v_p;
    }

    if dot(b[1], b[1]) < dot(b[2], b[2]) {
        let b_p = b[1];
        b[1] = b[2];
        b[2] = -b_p;
        let v_p = v[1];
        v[1] = v[2];
        v[2] = -v_p;
    }

    // Build `u` as a rotation from the longest columns, then measure the columns
    // along it. The last value takes the sign that the rotation leaves over.
    // Clamping keeps rounding from breaking the order.
    let longest = length(b[0]);

    var u0 = vec3f(1.0, 0.0, 0.0);
    if longest > 0.0 {
        u0 = normalize(b[0]);
    }
    var toward = b[1];
    if dot(toward, toward) <= min_direction_squared * longest * longest {
        // Only one direction is left. Carry the others along with it.
        toward = rotation_matrix_from_to(v[0], u0) * v[1];
    }
    let u1 = unit_perpendicular(u0, toward);
    let u2 = cross(u0, u1);
    let middle = clamp(dot(u1, b[1]), 0.0, longest);
    let last = clamp(dot(u2, b[2]), -middle, middle);
    return Svd_mat3x3f(
            mat3x3f(
                u0,
                u1,
                u2,
            ),
            vec3f(longest, middle, last) * scale.y,
            v,
        );
}

/// A polar decomposition: the original matrix is `rotation * stretch`.
/// @family Polar
/// @variant type=mat2x2f
public struct Polar_mat2x2f {
    /// The rotation nearest to the original matrix.
    rotation: mat2x2f,

    /// Symmetric matrix that scales along perpendicular axes. One scale is
    /// negative when the original matrix mirrors space.
    stretch: mat2x2f,
}

/// A polar decomposition: the original matrix is `rotation * stretch`.
/// @family Polar
/// @variant type=mat3x3f
public struct Polar_mat3x3f {
    /// The rotation nearest to the original matrix.
    rotation: mat3x3f,

    /// Symmetric matrix that scales along perpendicular axes. One scale is
    /// negative when the original matrix mirrors space.
    stretch: mat3x3f,
}

/// Returns the polar decomposition of `m`: a rotation and a symmetric `stretch`
/// with `m = rotation * stretch`.
///
/// `rotation` is the rotation nearest to `m`, with the smallest sum of squared
/// differences between entries. Use it to extract the rotation from a deformed
/// or scaled transform, to clean up a rotation matrix that has drifted, or for
/// shape matching, where `m` sums the outer products of matching points.
///
/// For a mirrored `m`, whose determinant is negative, the smallest scale in
/// `stretch` is negative. The result can then jump as `m` changes.
///
/// Flattening the plane to a line is safe: the nearest rotation is still unique,
/// and it changes smoothly as `m` passes through the flat state.
///
/// Several rotations are equally near when `m` is zero or a uniformly scaled
/// reflection. The identity is returned in that case.
///
/// The product of the factors matches every entry of `m` to within about 2^-19
/// times the largest singular value. `stretch` is exactly symmetric, and
/// `rotation` is orthonormal to about 2^-19.
///
/// @family polar
/// @variant type=mat2x2f
@must_use public fn polar_mat2x2f(m: mat2x2f) -> Polar_mat2x2f {
    // The nearest rotation by an angle has its cosine and sine proportional to
    // these two entries. Each is a single rounded sum, so cancellation is harmless.
    let direction = vec2f(m[0].x + m[1].y, m[0].y - m[1].x);
    let largest = max(abs(direction.x), abs(direction.y));
    var turn = vec2f(1.0, 0.0);
    if largest > 0.0 {
        turn = normalize(direction * unit_scale(largest).x);
    }
    let rotation = mat2x2f(
            turn,
            vec2f(-turn.y, turn.x),
        );

    // Average with the transpose to remove the asymmetry left by rounding.
    let stretch = transpose(rotation) * m;
    return Polar_mat2x2f(rotation, 0.5 * (stretch + transpose(stretch)));
}

/// Returns the polar decomposition of `m`: a rotation and a symmetric `stretch`
/// with `m = rotation * stretch`.
///
/// `rotation` is the rotation nearest to `m`, with the smallest sum of squared
/// differences between entries. Use it to extract the rotation from a deformed
/// or scaled transform, to clean up a rotation matrix that has drifted, or for
/// shape matching, where `m` sums the outer products of matching points.
///
/// For a mirrored `m`, whose determinant is negative, the smallest scale in
/// `stretch` is negative. The result can then jump as `m` changes.
///
/// Flattening space to a plane is safe: the nearest rotation is still unique, and
/// it changes smoothly as `m` passes through the flat state.
///
/// Several rotations are equally near in these cases:
/// - When `m` flattens space to a line, `rotation` is the smallest turn that
///   takes the stretched direction to its image. This applies when the second
///   singular value is below about 2^-22 of the first.
/// - When `m` is zero, `rotation` is the identity.
/// - When `m` mirrors space and its two smallest scales are equal in magnitude,
///   `rotation` is one of the nearest.
///
/// Near these cases, rounding can turn `rotation` noticeably. With `values` from
/// [`svd`], the error in radians is about 2^-19 times
/// `values.x / (values.y + values.z)`.
///
/// The product of the factors matches every entry of `m` to within about 2^-19
/// times the largest singular value. `stretch` is exactly symmetric, and
/// `rotation` is orthonormal to about 2^-19.
///
/// @family polar
/// @variant type=mat3x3f
@must_use public fn polar_mat3x3f(m: mat3x3f) -> Polar_mat3x3f {
    let parts = svd_mat3x3f(m);
    let rotation = parts.u * transpose(parts.v);

    // Average with the transpose to remove the asymmetry left by rounding.
    let stretch = transpose(rotation) * m;
    return Polar_mat3x3f(rotation, 0.5 * (stretch + transpose(stretch)));
}

/// A QR decomposition: the original matrix is `q * r`.
/// @family Qr
/// @variant type=mat2x2f
public struct Qr_mat2x2f {
    /// Rotation whose first column points along the first original column.
    q: mat2x2f,

    /// Upper triangular matrix: every entry below the diagonal is `0`. Only the
    /// last diagonal entry can be negative.
    r: mat2x2f,
}

/// A QR decomposition: the original matrix is `q * r`.
/// @family Qr
/// @variant type=mat3x3f
public struct Qr_mat3x3f {
    /// Rotation whose first column points along the first original column.
    q: mat3x3f,

    /// Upper triangular matrix: every entry below the diagonal is `0`. Only the
    /// last diagonal entry can be negative.
    r: mat3x3f,
}

/// Returns the QR decomposition of `m`: a rotation `q` and an upper triangular
/// `r` with `m = q * r`.
///
/// Use it to make the columns of `m` perpendicular while keeping the direction of
/// the first, or to split a transform into a rotation, scales and shears. The
/// diagonal of `r` holds the scales. Its last entry has the sign of the
/// determinant of `m`, and the others are never negative.
///
/// The factors are unique when `m` is invertible. Otherwise a zero first column
/// gives `q` a first column of +x.
///
/// Each column of `q * r` matches that column of `m` to within about 2^-20 times
/// its length, so columns of very different sizes all keep their accuracy. `q` is
/// orthonormal to about 2^-20.
///
/// @family qr
/// @variant type=mat2x2f
@must_use public fn qr_mat2x2f(m: mat2x2f) -> Qr_mat2x2f {
    // Scale each column to a largest entry near 1. This leaves `q` unchanged.

    let scale0 = unit_scale(max(abs(m[0].x), abs(m[0].y)));

    let a0 = m[0] * scale0.x;

    let scale1 = unit_scale(max(abs(m[1].x), abs(m[1].y)));

    let a1 = m[1] * scale1.x;

    let length0 = length(a0);

    var q0 = vec2f(1.0, 0.0);
    if length0 > 0.0 {
        q0 = normalize(a0);
    }
    let q1 = vec2f(-q0.y, q0.x);

    return Qr_mat2x2f(
            mat2x2f(
                q0,
                q1,
            ),
            mat2x2f(
                vec2f(length0 * scale0.y, 0.0),
                vec2f(dot(q0, a1), dot(q1, a1)) * scale1.y,
            ),
        );
}

/// Returns the QR decomposition of `m`: a rotation `q` and an upper triangular
/// `r` with `m = q * r`.
///
/// Use it to make the columns of `m` perpendicular while keeping the direction of
/// the first, or to split a transform into a rotation, scales and shears. The
/// diagonal of `r` holds the scales. Its last entry has the sign of the
/// determinant of `m`, and the others are never negative.
///
/// The factors are unique when `m` is invertible. Otherwise a zero first column
/// gives `q` a first column of +x, and a second column that is parallel to the first
/// gives about `0` on the diagonal of `r` and any perpendicular direction in `q`. A
/// column counts as parallel when the sine of the angle is below about 2^-22.
///
/// Each column of `q * r` matches that column of `m` to within about 2^-20 times
/// its length, so columns of very different sizes all keep their accuracy. `q` is
/// orthonormal to about 2^-20.
///
/// @family qr
/// @variant type=mat3x3f
@must_use public fn qr_mat3x3f(m: mat3x3f) -> Qr_mat3x3f {
    // Scale each column to a largest entry near 1. This leaves `q` unchanged.

    let scale0 = unit_scale(max(abs(m[0].x), max(abs(m[0].y), abs(m[0].z))));

    let a0 = m[0] * scale0.x;

    let scale1 = unit_scale(max(abs(m[1].x), max(abs(m[1].y), abs(m[1].z))));

    let a1 = m[1] * scale1.x;

    let scale2 = unit_scale(max(abs(m[2].x), max(abs(m[2].y), abs(m[2].z))));

    let a2 = m[2] * scale2.x;

    let length0 = length(a0);

    var q0 = vec3f(1.0, 0.0, 0.0);
    if length0 > 0.0 {
        q0 = normalize(a0);
    }

    // Take the second direction from the second column, unless only rounding
    // error is left of it.
    var toward = a1 - q0 * dot(q0, a1);
    if dot(toward, toward) <= min_direction_squared * dot(a1, a1) {
        toward = rotation_matrix_from_to(vec3f(1.0, 0.0, 0.0), q0)[1];
    }
    let q1 = unit_perpendicular(q0, toward);
    let q2 = cross(q0, q1);

    return Qr_mat3x3f(
            mat3x3f(
                q0,
                q1,
                q2,
            ),
            mat3x3f(
                vec3f(length0 * scale0.y, 0.0, 0.0),
                vec3f(dot(q0, a1), max(dot(q1, a1), 0.0), 0.0) * scale1.y,
                vec3f(dot(q0, a2), dot(q1, a2), dot(q2, a2)) * scale2.y,
            ),
        );
}
