// Generated from src/shaders/linalg/qr.test.wesl.j2. Do not edit.
import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::linalg::decomposition::{qr_mat2x2f, qr_mat3x3f};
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

// 2^-20, the documented bound.
const tol = 0.00000095367431640625;

@expects(vec4<bool>(true))
fn test_qr_sweep_mat3x3f(lane: u32) -> vec4<bool> {
    let m = difficult_matrix(lane);
    let f = qr_mat3x3f(m);
    let product = f.q * f.r;
    let allowed = vec3f(length(m[0]), length(m[1]), length(m[2])) * tol;
    return vec4(
            all(abs(product[0] - m[0]) <= vec3f(allowed.x))
            && all(abs(product[1] - m[1]) <= vec3f(allowed.y))
            && all(abs(product[2] - m[2]) <= vec3f(allowed.z)),
            is_rotation_mat3x3f(f.q, tol),
            f.r[0].y == 0.0 && f.r[0].z == 0.0 && f.r[1].z == 0.0,
            f.r[0].x >= 0.0 && f.r[1].y >= 0.0,
        );
}

@expects(vec3<bool>(true))
fn test_qr_sweep_mat2x2f(lane: u32) -> vec3<bool> {
    let full = difficult_matrix(lane);
    let m = mat2x2f(
            full[0].xy,
            full[1].xy,
        );
    let f = qr_mat2x2f(m);
    let product = f.q * f.r;
    return vec3(
            all(abs(product[0] - m[0]) <= vec2f(length(m[0]) * tol))
            && all(abs(product[1] - m[1]) <= vec2f(length(m[1]) * tol)),
            is_rotation_mat2x2f(f.q, tol),
            f.r[0].y == 0.0 && f.r[0].x >= 0.0,
        );
}

@expects(vec4<bool>(true))
fn test_qr_full_range_mat3x3f(lane: u32) -> vec4<bool> {
    let m = full_range_matrix(lane);
    let f = qr_mat3x3f(m);
    let product = f.q * f.r;
    let allowed = vec3f(length(m[0]), length(m[1]), length(m[2])) * tol;
    return vec4(
            all(abs(product[0] - m[0]) <= vec3f(allowed.x))
            && all(abs(product[1] - m[1]) <= vec3f(allowed.y))
            && all(abs(product[2] - m[2]) <= vec3f(allowed.z)),
            is_rotation_mat3x3f(f.q, tol),
            f.r[0].y == 0.0 && f.r[0].z == 0.0 && f.r[1].z == 0.0,
            f.r[0].x >= 0.0 && f.r[1].y >= 0.0,
        );
}

@expects(vec3<bool>(true))
fn test_qr_full_range_mat2x2f(lane: u32) -> vec3<bool> {
    let full = full_range_matrix(lane);
    let m = mat2x2f(
            full[0].xy,
            full[1].xy,
        );
    let f = qr_mat2x2f(m);
    let product = f.q * f.r;
    return vec3(
            all(abs(product[0] - m[0]) <= vec2f(length(m[0]) * tol))
            && all(abs(product[1] - m[1]) <= vec2f(length(m[1]) * tol)),
            is_rotation_mat2x2f(f.q, tol),
            f.r[0].y == 0.0 && f.r[0].x >= 0.0,
        );
}

// The columns are already perpendicular, so `r` is diagonal and holds the scale.
@expects(vec2<bool>(true))
fn test_qr_scaled_rotation_mat2x2f(lane: u32) -> vec2<bool> {
    let d = turn_direction(lane);
    let scale = turn_scale(lane);
    let turn = mat2x2f(
            d,
            vec2f(-d.y, d.x),
        );
    let f = qr_mat2x2f(
            mat2x2f(
                turn[0],
                turn[1],
            ) * scale,
        );
    return vec2(
            entries_within_mat2x2f(f.q, turn, tol),
            entries_within_mat2x2f(
                f.r,
                mat2x2f(
                    scale, 0.0,
                    0.0, scale,
                ),
                tol * scale,
            ),
        );
}

// The columns are already perpendicular, so `r` is diagonal and holds the scale.
@expects(vec2<bool>(true))
fn test_qr_scaled_reflection_mat2x2f(lane: u32) -> vec2<bool> {
    let d = turn_direction(lane);
    let scale = turn_scale(lane);
    let turn = mat2x2f(
            d,
            vec2f(-d.y, d.x),
        );
    let f = qr_mat2x2f(
            mat2x2f(
                turn[0],
                -turn[1],
            ) * scale,
        );
    return vec2(
            entries_within_mat2x2f(f.q, turn, tol),
            entries_within_mat2x2f(
                f.r,
                mat2x2f(
                    scale, 0.0,
                    0.0, -scale,
                ),
                tol * scale,
            ),
        );
}

// The last diagonal entry has the sign of the determinant.
@expects(vec2<bool>(true))
fn test_qr_known_rotated_mat3x3f() -> vec2<bool> {
    let r = mat3x3f(
            vec3f(3.0, 0.0, 0.0),
            vec3f(-3.0, 6.0, 0.0),
            vec3f(6.0, 9.0, 12.0),
        );
    let f = qr_mat3x3f(known_u() * r);
    return vec2(
            entries_within_mat3x3f(f.q, known_u(), 0.000001),
            entries_within_mat3x3f(f.r, r, 0.00001),
        );
}

// The last diagonal entry has the sign of the determinant.
@expects(vec2<bool>(true))
fn test_qr_known_mirrored_mat3x3f() -> vec2<bool> {
    let r = mat3x3f(
            vec3f(3.0, 0.0, 0.0),
            vec3f(-3.0, 6.0, 0.0),
            vec3f(6.0, 9.0, -12.0),
        );
    let f = qr_mat3x3f(known_u() * r);
    return vec2(
            entries_within_mat3x3f(f.q, known_u(), 0.000001),
            entries_within_mat3x3f(f.r, r, 0.00001),
        );
}

// Columns (3, 4) and (1, 2), then the same with the second negated.
@expects(vec3<bool>(true))
fn test_qr_known_mat2x2f() -> vec3<bool> {
    let turned = qr_mat2x2f(
            mat2x2f(
                vec2f(3.0, 4.0),
                vec2f(1.0, 2.0),
            ),
        );
    let mirrored = qr_mat2x2f(
            mat2x2f(
                vec2f(3.0, 4.0),
                vec2f(-1.0, -2.0),
            ),
        );
    return vec3(
            entries_within_mat2x2f(
                turned.q,
                mat2x2f(
                    vec2f(0.6, 0.8),
                    vec2f(-0.8, 0.6),
                ),
                0.000001,
            ),
            entries_within_mat2x2f(
                turned.r,
                mat2x2f(
                    vec2f(5.0, 0.0),
                    vec2f(2.2, 0.4),
                ),
                0.000003,
            ),
            entries_within_mat2x2f(
                mirrored.r,
                mat2x2f(
                    vec2f(5.0, 0.0),
                    vec2f(-2.2, -0.4),
                ),
                0.000003,
            ),
        );
}

// A zero first column gives a first direction of +x.
@expects(vec2<bool>(true))
fn test_qr_zero_first_column_mat3x3f() -> vec2<bool> {
    let f = qr_mat3x3f(
            mat3x3f(
                vec3f(0.0),
                vec3f(5.0, 0.0, 2.0),
                vec3f(0.0, 3.0, 0.0),
            ),
        );
    return vec2(
            entries_within_mat3x3f(
                f.q,
                mat3x3f(
                    vec3f(1.0, 0.0, 0.0),
                    vec3f(0.0, 0.0, 1.0),
                    vec3f(0.0, -1.0, 0.0),
                ),
                0.000001,
            ),
            entries_within_mat3x3f(
                f.r,
                mat3x3f(
                    vec3f(0.0),
                    vec3f(5.0, 2.0, 0.0),
                    vec3f(0.0, 0.0, -3.0),
                ),
                0.000003,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_qr_zero() -> vec4<bool> {
    let three = qr_mat3x3f(mat3x3f());
    let two = qr_mat2x2f(mat2x2f());
    return vec4(
            entries_within_mat3x3f(three.q, diagonal(vec3f(1.0)), 0.000001),
            entries_within_mat3x3f(three.r, mat3x3f(), 0.0),
            entries_within_mat2x2f(
                two.q,
                mat2x2f(
                    1.0, 0.0,
                    0.0, 1.0,
                ),
                0.0,
            ),
            entries_within_mat2x2f(two.r, mat2x2f(), 0.0),
        );
}
