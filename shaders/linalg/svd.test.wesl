// Generated from src/shaders/linalg/svd.test.wesl.j2. Do not edit.
import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::linalg::decomposition::{svd_mat2x2f, svd_mat3x3f};
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec2f, approx_eq_abs_vec3f};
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
fn is_rotation_mat2x2f(r: mat2x2f, tol: f32) -> bool {
    let identity = mat2x2f(
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
        );
    return entries_within_mat2x2f(transpose(r) * r, identity, tol) && determinant(r) > 0.5;
}

// Whether every entry of `a` is within `tol` of the same entry of `b`.
fn entries_within_mat2x2f(a: mat2x2f, b: mat2x2f, tol: f32) -> bool {
    return all(abs(a[0] - b[0]) <= vec2f(tol)) && all(abs(a[1] - b[1]) <= vec2f(tol));
}

// A lower bound on the largest singular value of `a`, from its entries alone.
fn least_scale_mat2x2f(a: mat2x2f) -> f32 {
    return sqrt((dot(a[0], a[0]) + dot(a[1], a[1])) / 2.0);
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

// A unit vector for `lane`. A quarter of them point exactly along an axis.
fn turn_direction(lane: u32) -> vec2f {
    let axes = array(vec2f(1.0, 0.0), vec2f(0.0, 1.0), vec2f(-1.0, 0.0), vec2f(0.0, -1.0));
    return select(normalize(random_vector(lane, 7u).xy), axes[(lane / 4u) % 4u], lane % 4u == 0u);
}

// A power of two for `lane`, from 2^-60 to 2^60.
fn turn_scale(lane: u32) -> f32 {
    return ldexp(1.0, i32(lane % 121u) - 60);
}

// 2^-19, the documented bound.
const tol = 0.0000019073486328125;

@expects(vec4<bool>(true))
fn test_svd_sweep_mat3x3f(lane: u32) -> vec4<bool> {
    let m = difficult_matrix(lane);
    let s = svd_mat3x3f(m);
    let product = s.u * diagonal(s.values) * transpose(s.v);
    return vec4(
            entries_within_mat3x3f(product, m, tol * least_scale_mat3x3f(m)),
            is_rotation_mat3x3f(s.u, tol),
            is_rotation_mat3x3f(s.v, tol),
            s.values.x >= s.values.y && s.values.y >= abs(s.values.z),
        );
}

@expects(vec4<bool>(true))
fn test_svd_sweep_mat2x2f(lane: u32) -> vec4<bool> {
    let full = difficult_matrix(lane);
    let m = mat2x2f(
            full[0].xy,
            full[1].xy,
        );
    let s = svd_mat2x2f(m);
    let product = s.u * mat2x2f(
            s.values.x, 0.0,
            0.0, s.values.y,
        ) * transpose(s.v);
    return vec4(
            entries_within_mat2x2f(product, m, tol * least_scale_mat2x2f(m)),
            is_rotation_mat2x2f(s.u, tol),
            is_rotation_mat2x2f(s.v, tol),
            s.values.x >= abs(s.values.y),
        );
}

@expects(vec4<bool>(true))
fn test_svd_full_range_mat3x3f(lane: u32) -> vec4<bool> {
    let m = full_range_matrix(lane);
    let s = svd_mat3x3f(m);
    let product = s.u * diagonal(s.values) * transpose(s.v);
    return vec4(
            entries_within_mat3x3f(product, m, tol * least_scale_mat3x3f(m)),
            is_rotation_mat3x3f(s.u, tol),
            is_rotation_mat3x3f(s.v, tol),
            s.values.x >= s.values.y && s.values.y >= abs(s.values.z),
        );
}

@expects(vec4<bool>(true))
fn test_svd_full_range_mat2x2f(lane: u32) -> vec4<bool> {
    let full = full_range_matrix(lane);
    let m = mat2x2f(
            full[0].xy,
            full[1].xy,
        );
    let s = svd_mat2x2f(m);
    let product = s.u * mat2x2f(
            s.values.x, 0.0,
            0.0, s.values.y,
        ) * transpose(s.v);
    return vec4(
            entries_within_mat2x2f(product, m, tol * least_scale_mat2x2f(m)),
            is_rotation_mat2x2f(s.u, tol),
            is_rotation_mat2x2f(s.v, tol),
            s.values.x >= abs(s.values.y),
        );
}

// Both singular values of a scaled rotation have the scale as their magnitude.
@expects(vec4<bool>(true))
fn test_svd_scaled_rotation_mat2x2f(lane: u32) -> vec4<bool> {
    let d = turn_direction(lane);
    let scale = turn_scale(lane);
    let m = mat2x2f(
            d,
            vec2f(-d.y, d.x),
        ) * scale;
    let s = svd_mat2x2f(m);
    let product = s.u * mat2x2f(
            s.values.x, 0.0,
            0.0, s.values.y,
        ) * transpose(s.v);
    return vec4(
            entries_within_mat2x2f(product, m, tol * scale),
            is_rotation_mat2x2f(s.u, tol),
            is_rotation_mat2x2f(s.v, tol),
            approx_eq_abs_vec2f(s.values, vec2f(scale, scale), tol * scale),
        );
}

// Both singular values of a scaled reflection have the scale as their magnitude.
@expects(vec4<bool>(true))
fn test_svd_scaled_reflection_mat2x2f(lane: u32) -> vec4<bool> {
    let d = turn_direction(lane);
    let scale = turn_scale(lane);
    let m = mat2x2f(
            d,
            -vec2f(-d.y, d.x),
        ) * scale;
    let s = svd_mat2x2f(m);
    let product = s.u * mat2x2f(
            s.values.x, 0.0,
            0.0, s.values.y,
        ) * transpose(s.v);
    return vec4(
            entries_within_mat2x2f(product, m, tol * scale),
            is_rotation_mat2x2f(s.u, tol),
            is_rotation_mat2x2f(s.v, tol),
            approx_eq_abs_vec2f(s.values, vec2f(scale, -scale), tol * scale),
        );
}

// The largest value is along the second axis of the factors, so this also
// checks that the columns are sorted with the values.
@expects(vec4<bool>(true))
fn test_svd_known_rotated_mat3x3f() -> vec4<bool> {
    let u = known_u();
    let v = known_v();
    let s = svd_mat3x3f(u * diagonal(vec3f(4.0, 8.0, 1.0)) * transpose(v));
    return vec4(
            approx_eq_abs_vec3f(s.values, vec3f(8.0, 4.0, 1.0), 0.00001),
            abs(dot(s.u[0], u[1])) > 0.999999 && abs(dot(s.v[0], v[1])) > 0.999999,
            abs(dot(s.u[1], u[0])) > 0.999999 && abs(dot(s.v[1], v[0])) > 0.999999,
            abs(dot(s.u[2], u[2])) > 0.999999 && abs(dot(s.v[2], v[2])) > 0.999999,
        );
}

// The largest value is along the second axis of the factors, so this also
// checks that the columns are sorted with the values.
@expects(vec4<bool>(true))
fn test_svd_known_mirrored_mat3x3f() -> vec4<bool> {
    let u = known_u();
    let v = known_v();
    let s = svd_mat3x3f(u * diagonal(vec3f(4.0, 8.0, -1.0)) * transpose(v));
    return vec4(
            approx_eq_abs_vec3f(s.values, vec3f(8.0, 4.0, -1.0), 0.00001),
            abs(dot(s.u[0], u[1])) > 0.999999 && abs(dot(s.v[0], v[1])) > 0.999999,
            abs(dot(s.u[1], u[0])) > 0.999999 && abs(dot(s.v[1], v[0])) > 0.999999,
            abs(dot(s.u[2], u[2])) > 0.999999 && abs(dot(s.v[2], v[2])) > 0.999999,
        );
}

// The largest value is along the second axis of the factors, so this also
// checks that the columns are sorted with the values.
@expects(vec4<bool>(true))
fn test_svd_known_flattened_mat3x3f() -> vec4<bool> {
    let u = known_u();
    let v = known_v();
    let s = svd_mat3x3f(u * diagonal(vec3f(4.0, 8.0, 0.0)) * transpose(v));
    return vec4(
            approx_eq_abs_vec3f(s.values, vec3f(8.0, 4.0, 0.0), 0.00001),
            abs(dot(s.u[0], u[1])) > 0.999999 && abs(dot(s.v[0], v[1])) > 0.999999,
            abs(dot(s.u[1], u[0])) > 0.999999 && abs(dot(s.v[1], v[0])) > 0.999999,
            abs(dot(s.u[2], u[2])) > 0.999999 && abs(dot(s.v[2], v[2])) > 0.999999,
        );
}

// Rows (3, 0) and (4, 5) have singular values sqrt(45) and sqrt(5). Swapping the
// rows mirrors the plane and negates the second.
@expects(vec2<bool>(true))
fn test_svd_known_mat2x2f() -> vec2<bool> {
    let turned = svd_mat2x2f(
            mat2x2f(
                vec2f(3.0, 4.0),
                vec2f(0.0, 5.0),
            ),
        );
    let mirrored = svd_mat2x2f(
            mat2x2f(
                vec2f(4.0, 3.0),
                vec2f(5.0, 0.0),
            ),
        );
    return vec2(
            approx_eq_abs_vec2f(turned.values, vec2f(6.7082039, 2.2360680), 0.00001),
            approx_eq_abs_vec2f(mirrored.values, vec2f(6.7082039, -2.2360680), 0.00001),
        );
}

@expects(array<f32, 10>(0.0, 0.0, 1.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0))
fn test_svd_zero_mat2x2f() -> array<f32, 10> {
    let s = svd_mat2x2f(mat2x2f());
    return array(
            s.values.x,
            s.values.y,
            s.u[0].x,
            s.u[0].y,
            s.u[1].x,
            s.u[1].y,
            s.v[0].x,
            s.v[0].y,
            s.v[1].x,
            s.v[1].y,
        );
}

@expects(vec3<bool>(true))
fn test_svd_zero_mat3x3f() -> vec3<bool> {
    let s = svd_mat3x3f(mat3x3f());
    let identity = diagonal(vec3f(1.0));
    return vec3(
            all(s.values == vec3f(0.0)),
            entries_within_mat3x3f(s.u, identity, 0.000001),
            entries_within_mat3x3f(s.v, identity, 0.000001),
        );
}
