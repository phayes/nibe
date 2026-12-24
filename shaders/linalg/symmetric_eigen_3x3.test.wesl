// Generated from src/shaders/linalg/symmetric_eigen_3x3.test.wesl.j2. Do not edit.
import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::linalg::decomposition::symmetric_eigen_3x3;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;
import nibe_gpu::transforms::quaternion::quat_to_mat3;

// Pseudorandom vector `i` for `lane`, with components in [-1, 1).
fn random_vector(lane: u32, i: u32) -> vec3f {
    return vec3f(pcg3d(vec3u(lane, i, 11u)) >> vec3u(8u)) / 8388608.0 - 1.0;
}

// A pseudorandom rotation for `lane`, from a unit quaternion.
fn random_rotation(lane: u32, i: u32) -> mat3x3f {
    return quat_to_mat3(normalize(vec4f(random_vector(lane, i), 0.5)));
}

// A matrix for `lane`, cycling through ordinary and difficult kinds. A third of
// them are scaled by 2^40 and another third by 2^-40.
fn difficult_matrix(lane: u32) -> mat3x3f {
    let a = random_vector(lane, 0u);
    let b = random_vector(lane, 1u);
    let c = random_vector(lane, 2u);
    var full = mat3x3f(
            a,
            b,
            c,
        );
    switch lane % 9u {
        // Small integers, with many singular matrices and repeated values.
        case 1u {
            full = mat3x3f(
                    round(a),
                    round(b),
                    round(c),
                );
        }
        // Columns, then rows, of very different lengths.
        case 2u {
            full = mat3x3f(
                    a,
                    b * 0.0009765625,
                    c * 0.00000095367431640625,
                );
        }
        case 3u {
            full = transpose(
                    mat3x3f(
                        a * 0.00000095367431640625,
                        b,
                        c * 0.0009765625,
                    ),
                );
        }
        // Rank one, then a last column that depends on the first two.
        case 4u {
            full = mat3x3f(
                    a * c.x,
                    a * c.y,
                    a * c.z,
                );
        }
        case 5u {
            full = mat3x3f(
                    a,
                    b,
                    0.5 * a - b,
                );
        }
        // Nearly a rotation, then nearly a reflection.
        case 6u {
            full = random_rotation(lane, 3u) + mat3x3f(
                    a,
                    b,
                    c,
                ) * 0.0000002384185791015625;
        }
        case 7u {
            full = -1.0 * random_rotation(lane, 3u) + mat3x3f(
                    a,
                    b,
                    c,
                ) * 0.0000002384185791015625;
        }
        // Nearly parallel columns.
        case 8u {
            full = mat3x3f(
                    a,
                    a + b * 0.0000152587890625,
                    a + c * 0.0000152587890625,
                );
        }
        default {}
    }
    let scales = array(1.0, 1099511627776.0, 9.094947017729282379150390625e-13);
    let scale = scales[(lane / 9u) % 3u];
    return full * scale;
}

// Vector `i` for `lane`, whose components have random signs and magnitudes from
// 2^-60 to 2^60. In a third of the lanes, every magnitude is within a factor of 2
// of 2^60, and in another third of 2^-60.
fn full_range_vector(lane: u32, i: u32) -> vec3f {
    let lows = array(-60i, 59i, -60i);
    let counts = array(120u, 1u, 1u);
    let kind = lane % 3u;
    let bits = pcg3d(vec3u(lane, i, 17u));
    let exponent = vec3i(lows[kind]) + vec3i((bits >> vec3u(8u)) % vec3u(counts[kind]));
    let magnitude = 1.0 + vec3f(pcg3d(vec3u(lane, i, 13u)) >> vec3u(9u)) / 8388608.0;
    return ldexp(select(magnitude, -magnitude, (bits & vec3u(128u)) != vec3u(0u)), exponent);
}

// A matrix for `lane` with entries across the library's supported range.
fn full_range_matrix(lane: u32) -> mat3x3f {
    return mat3x3f(
            full_range_vector(lane, 0u),
            full_range_vector(lane, 1u),
            full_range_vector(lane, 2u),
        );
}

// Whether `r` has orthonormal columns within `tol` and does not mirror space.
fn is_rotation_mat3x3f(r: mat3x3f, tol: f32) -> bool {
    let identity = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    return entries_within_mat3x3f(transpose(r) * r, identity, tol) && determinant(r) > 0.5;
}

// Whether every entry of `a` is within `tol` of the same entry of `b`.
fn entries_within_mat3x3f(a: mat3x3f, b: mat3x3f, tol: f32) -> bool {
    return all(abs(a[0] - b[0]) <= vec3f(tol)) && all(abs(a[1] - b[1]) <= vec3f(tol))
        && all(abs(a[2] - b[2]) <= vec3f(tol));
}

// A lower bound on the largest singular value of `a`, from its entries alone.
fn least_scale_mat3x3f(a: mat3x3f) -> f32 {
    return sqrt((dot(a[0], a[0]) + dot(a[1], a[1]) + dot(a[2], a[2])) / 3.0);
}

// Columns (1, 2, 2) / 3, (2, 1, -2) / 3 and (-2, 2, -1) / 3.
fn known_u() -> mat3x3f {
    return mat3x3f(
            vec3f(1.0, 2.0, 2.0),
            vec3f(2.0, 1.0, -2.0),
            vec3f(-2.0, 2.0, -1.0),
        ) * (1.0 / 3.0);
}

// Turns the xy plane by the angle of a 3-4-5 triangle.
fn known_v() -> mat3x3f {
    return mat3x3f(
            vec3f(0.6, 0.8, 0.0),
            vec3f(-0.8, 0.6, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
}

fn diagonal(d: vec3f) -> mat3x3f {
    return mat3x3f(
            vec3f(d.x, 0.0, 0.0),
            vec3f(0.0, d.y, 0.0),
            vec3f(0.0, 0.0, d.z),
        );
}

// 2^-19, the documented bound.
const tol = 0.0000019073486328125;

@expects(vec3<bool>(true))
fn test_symmetric_eigen_3x3_sweep(lane: u32) -> vec3<bool> {
    // Symmetrize the shared matrices. In a third of the lanes, use a rotated
    // diagonal matrix with an equal or nearly equal pair of eigenvalues instead.
    let a = difficult_matrix(lane);
    var m = 0.5 * (a + transpose(a));
    if lane % 3u == 1u {
        let r = random_rotation(lane, 5u);
        let nearly = f32(lane % 4u) * 0.00000011920928955078125;
        let stretch = r * diagonal(vec3f(1.0, 1.0 + nearly, random_vector(lane, 6u).x))
            * transpose(r);
        m = 0.5 * (stretch + transpose(stretch));
    }

    // Replace the entries above the diagonal, which must not be read.
    var lower = m;
    lower[1].x = 7e20;
    lower[2].x = 8e20;
    lower[2].y = 9e20;
    let e = symmetric_eigen_3x3(lower);

    // For a symmetric matrix, the eigenvalue magnitudes are the singular values.
    let product = e.vectors * diagonal(e.values) * transpose(e.vectors);
    return vec3(
            entries_within_mat3x3f(product, m, tol * least_scale_mat3x3f(m)),
            is_rotation_mat3x3f(e.vectors, tol),
            e.values.x <= e.values.y && e.values.y <= e.values.z,
        );
}

@expects(vec3<bool>(true))
fn test_symmetric_eigen_3x3_full_range(lane: u32) -> vec3<bool> {
    // Mirror the lower triangle, so that every entry stays in the supported range.
    let a = full_range_matrix(lane);
    let m = mat3x3f(
            a[0],
            vec3f(a[0].y, a[1].yz),
            vec3f(a[0].z, a[1].z, a[2].z),
        );
    let e = symmetric_eigen_3x3(m);
    let product = e.vectors * diagonal(e.values) * transpose(e.vectors);
    return vec3(
            entries_within_mat3x3f(product, m, tol * least_scale_mat3x3f(m)),
            is_rotation_mat3x3f(e.vectors, tol),
            e.values.x <= e.values.y && e.values.y <= e.values.z,
        );
}

@expects(vec4<bool>(true))
fn test_symmetric_eigen_3x3_known() -> vec4<bool> {
    // Eigenvalue 9 along (1, 2, 2) / 3, -3 along (2, 1, -2) / 3 and 2 along the
    // last column.
    let u = known_u();
    let e = symmetric_eigen_3x3(u * diagonal(vec3f(9.0, -3.0, 2.0)) * transpose(u));
    return vec4(
            approx_eq_abs_vec3f(e.values, vec3f(-3.0, 2.0, 9.0), 0.00001),
            abs(dot(e.vectors[0], u[1])) > 0.999999,
            abs(dot(e.vectors[1], u[2])) > 0.999999,
            abs(dot(e.vectors[2], u[0])) > 0.999999,
        );
}

// A multiple of the identity keeps the axes and the exact values.
@expects(array<f32, 12>(-3.0, -3.0, -3.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0))
fn test_symmetric_eigen_3x3_isotropic() -> array<f32, 12> {
    let e = symmetric_eigen_3x3(diagonal(vec3f(-3.0)));
    let v = e.vectors;
    return array(
            e.values.x,
            e.values.y,
            e.values.z,
            v[0].x,
            v[0].y,
            v[0].z,
            v[1].x,
            v[1].y,
            v[1].z,
            v[2].x,
            v[2].y,
            v[2].z,
        );
}

@expects(array<f32, 12>(0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0))
fn test_symmetric_eigen_3x3_zero() -> array<f32, 12> {
    let e = symmetric_eigen_3x3(diagonal(vec3f(0.0)));
    let v = e.vectors;
    return array(
            e.values.x,
            e.values.y,
            e.values.z,
            v[0].x,
            v[0].y,
            v[0].z,
            v[1].x,
            v[1].y,
            v[1].z,
            v[2].x,
            v[2].y,
            v[2].z,
        );
}

// Every off-diagonal entry is below the spacing of floats near 2^20, so all three
// eigenvalues round to nearly 2^20. The entries still make (1, 1, 1) the axis of
// the largest one. Solving without removing the common offset loses that axis.
@expects(true)
fn test_symmetric_eigen_3x3_common_offset() -> bool {
    let large = 1048576.0;
    let small = 0.0625;
    let e = symmetric_eigen_3x3(
            mat3x3f(
                vec3f(large, small, small),
                vec3f(small, large, small),
                vec3f(small, small, large),
            ),
        );
    return abs(dot(e.vectors[2], vec3f(0.57735027))) > 0.999999;
}
