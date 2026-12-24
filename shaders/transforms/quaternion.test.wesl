// Generated from src/shaders/transforms/quaternion.test.wesl.j2. Do not edit.
import nibe_gpu::transforms::quaternion::{
    quat_apply_rotation_vector,
    quat_conjugate,
    quat_from_axis_angle,
    quat_from_mat3,
    quat_from_rotation_vector,
    quat_from_to,
    quat_identity,
    quat_inverse,
    quat_mul,
    quat_nlerp,
    quat_normalize,
    quat_rotate,
    quat_slerp,
    quat_to_axis_angle,
    quat_to_mat3,
    quat_to_rotation_vector
};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f,
    approx_eq_each_mat3x3f,
    approx_eq_rel_vec3f
};

// Results without `sin`, `cos` or `atan` are within a few ULP of values no
// larger than 1; 1e-6 allows about 8 ULP.
const tol = 0.000001;

// `sin` and `cos` are within 2^-11 by WGSL's bound; one more ULP-scale term for
// the rest of the arithmetic stays below 2^-10.
const trig_tol = 0.0009765625;

// 1/sqrt(2): quarter turns about +x and +z.
const h = 0.7071067811865476;
const quarter_x = vec4f(h, 0.0, 0.0, h);
const quarter_z = vec4f(0.0, 0.0, h, h);

// The rotation by 120° about (1, 1, 1)/sqrt(3), which takes x to y, y to z
// and z to x.
const third_turn = vec4f(0.5, 0.5, 0.5, 0.5);

// Returns true when `a` and `b` are the same rotation: equal up to sign.
fn same_rotation(a: vec4f, b: vec4f, tolerance: f32) -> bool {
    return approx_eq_abs_vec4f(a, b, tolerance) || approx_eq_abs_vec4f(a, -b, tolerance);
}

// `quat_rotate`.

@expects(vec3<bool>(true))
fn test_quat_rotate_quarter_turns() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                quat_rotate(quarter_z, vec3f(1.0, 0.0, 0.0)),
                vec3f(0.0, 1.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                quat_rotate(quarter_x, vec3f(0.0, 1.0, 0.0)),
                vec3f(0.0, 0.0, 1.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                quat_rotate(third_turn, vec3f(0.0, 3.0, -2.0)),
                vec3f(-2.0, 0.0, 3.0),
                tol,
            ),
        );
}

// `quat_to_mat3`.

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_quat_to_mat3_quarter_z() -> mat3x3f {
    // Columns are the images of +x, +y and +z.
    let expected = mat3x3f(
            vec3f(0.0, 1.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    return approx_eq_each_mat3x3f(quat_to_mat3(quarter_z), expected, tol, 0.0);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_quat_to_mat3_third_turn() -> mat3x3f {
    let expected = mat3x3f(
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            vec3f(1.0, 0.0, 0.0),
        );
    return approx_eq_each_mat3x3f(quat_to_mat3(third_turn), expected, tol, 0.0);
}

// `quat_mul`.

@expects(vec2<bool>(true))
fn test_quat_mul_order() -> vec2<bool> {
    // A quarter turn about x, then one about z, is a third turn about
    // (1, 1, 1). The other order turns about (1, -1, 1).
    return vec2(
            approx_eq_abs_vec4f(quat_mul(quarter_z, quarter_x), vec4f(0.5, 0.5, 0.5, 0.5), tol),
            approx_eq_abs_vec4f(quat_mul(quarter_x, quarter_z), vec4f(0.5, -0.5, 0.5, 0.5), tol),
        );
}

@expects(vec4f(7.0, 9.0, -5.0, 5.0))
fn test_quat_mul_general() -> vec4f {
    // (1, 2, 3, 4) * (2, 0, -1, 1): vector part 4 * (2, 0, -1) + 1 * (1, 2, 3)
    // + (2 * -1 - 3 * 0, 3 * 2 - 1 * -1, 1 * 0 - 2 * 2) = (8, 0, -4) + (1, 2, 3)
    // + (-2, 7, -4); scalar 4 * 1 - (2 + 0 - 3). The product is exact.
    return quat_mul(vec4f(1.0, 2.0, 3.0, 4.0), vec4f(2.0, 0.0, -1.0, 1.0));
}

// `quat_conjugate`, `quat_inverse` and `quat_normalize`.

@expects(vec4f(-1.0, 2.0, -3.0, 4.0))
fn test_quat_conjugate() -> vec4f {
    return quat_conjugate(vec4f(1.0, -2.0, 3.0, 4.0));
}

@expects(vec2<bool>(true))
fn test_quat_inverse() -> vec2<bool> {
    // Squared lengths 4 and 25.
    return vec2(
            approx_eq_abs_vec4f(
                quat_inverse(vec4f(1.0, 1.0, 1.0, 1.0)),
                vec4f(-0.25, -0.25, -0.25, 0.25),
                tol,
            ),
            approx_eq_abs_vec4f(
                quat_inverse(vec4f(1.0, 2.0, 2.0, 4.0)),
                vec4f(-0.04, -0.08, -0.08, 0.16),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_quat_normalize() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                quat_normalize(vec4f(0.0, 0.0, 3.0, 4.0)),
                vec4f(0.0, 0.0, 0.6, 0.8),
                tol,
            ),
            all(quat_normalize(vec4f(0.0)) == vec4f(0.0, 0.0, 0.0, 1.0)),
        );
}

// `quat_from_axis_angle`.

@expects(vec3<bool>(true))
fn test_quat_from_axis_angle() -> vec3<bool> {
    let pi = 3.141592653589793;
    return vec3(
            approx_eq_abs_vec4f(
                quat_from_axis_angle(vec3f(0.0, 0.0, 1.0), 0.5 * pi),
                quarter_z,
                trig_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_axis_angle(vec3f(0.0, 1.0, 0.0), pi),
                vec4f(0.0, 1.0, 0.0, 0.0),
                trig_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_axis_angle(vec3f(1.0, 0.0, 0.0), -0.5 * pi),
                vec4f(-h, 0.0, 0.0, h),
                trig_tol,
            ),
        );
}

// `quat_to_axis_angle`.

// The half-angle has `angle_between`'s error: 4096 ULP of its distance to the
// nearest of 0, pi/2 and pi, plus a few times 2^-24. Doubled, that is at most
// 2 * 4096 * 2^-24 = 2^-11 for a half-angle of pi/4.
const angle_tol = 0.0005;

@expects(vec4<bool>(true))
fn test_quat_to_axis_angle_quarter() -> vec4<bool> {
    // Both signs of the quaternion give the same axis and angle; turning the
    // other way flips the axis. The third turn has half-angle pi/3, whose
    // distance to pi/2 is pi/6: 2 * 4096 ULP of pi/6 is 2^-12.
    let plus = quat_to_axis_angle(quarter_z);
    let minus = quat_to_axis_angle(-quarter_z);
    let third = quat_to_axis_angle(third_turn);
    let z = vec3f(0.0, 0.0, 1.0);
    let quarter = 1.5707963267948966;
    return vec4(
            approx_eq_abs_vec3f(plus.axis, z, tol)
            && approx_eq_abs_f32(plus.angle, quarter, angle_tol),
            approx_eq_abs_vec3f(minus.axis, z, tol)
            && approx_eq_abs_f32(minus.angle, quarter, angle_tol),
            approx_eq_abs_vec3f(third.axis, vec3f(0.5773502691896258), tol)
            && approx_eq_abs_f32(third.angle, 2.0943951023931953, angle_tol),
            approx_eq_abs_vec3f(quat_to_axis_angle(vec4f(0.0, 0.0, -h, h)).axis, -z, tol),
        );
}

@expects(vec3<bool>(true))
fn test_quat_to_axis_angle_identity_and_half_turn() -> vec3<bool> {
    // The identity has axis +x and angle 0. A half turn has a half-angle of
    // pi/2, where the angle error is a few times 2^-24, and either sign of the
    // axis is allowed for both `q` and `-q`.
    let identity = quat_to_axis_angle(quat_identity);
    let half = quat_to_axis_angle(vec4f(0.0, 1.0, 0.0, 0.0));
    let half_negated = quat_to_axis_angle(vec4f(0.0, -1.0, 0.0, 0.0));
    let y = vec3f(0.0, 1.0, 0.0);
    return vec3(
            all(identity.axis == vec3f(1.0, 0.0, 0.0)) && identity.angle == 0.0,
            (approx_eq_abs_vec3f(half.axis, y, tol) || approx_eq_abs_vec3f(half.axis, -y, tol))
            && approx_eq_abs_f32(half.angle, 3.141592653589793, tol),
            (approx_eq_abs_vec3f(half_negated.axis, y, tol)
                || approx_eq_abs_vec3f(half_negated.axis, -y, tol))
            && approx_eq_abs_f32(half_negated.angle, 3.141592653589793, tol),
        );
}

// `quat_from_mat3`: one case per branch.

@expects(vec4<bool>(true))
fn test_quat_from_mat3_half_turns() -> vec4<bool> {
    // The identity, and half turns about x, y and z: the trace branch and the
    // three diagonal branches. A half turn has w = 0, so either sign may come back.
    let x = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, -1.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
        );
    let y = mat3x3f(
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
        );
    let z = mat3x3f(
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, -1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let identity = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    return vec4(
            approx_eq_abs_vec4f(quat_from_mat3(identity), quat_identity, tol),
            same_rotation(quat_from_mat3(x), vec4f(1.0, 0.0, 0.0, 0.0), tol),
            same_rotation(quat_from_mat3(y), vec4f(0.0, 1.0, 0.0, 0.0), tol),
            same_rotation(quat_from_mat3(z), vec4f(0.0, 0.0, 1.0, 0.0), tol),
        );
}

@expects(vec3<bool>(true))
fn test_quat_from_mat3_general() -> vec3<bool> {
    // A quarter turn about z (positive trace), the third turn (zero trace, last
    // diagonal branch), and its inverse, whose quaternion has w >= 0 only after
    // the sign is chosen.
    let quarter = mat3x3f(
            vec3f(0.0, 1.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let third = mat3x3f(
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            vec3f(1.0, 0.0, 0.0),
        );
    let third_back = mat3x3f(
            vec3f(0.0, 0.0, 1.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
        );
    return vec3(
            approx_eq_abs_vec4f(quat_from_mat3(quarter), quarter_z, tol),
            approx_eq_abs_vec4f(quat_from_mat3(third), third_turn, tol),
            approx_eq_abs_vec4f(quat_from_mat3(third_back), vec4f(-0.5, -0.5, -0.5, 0.5), tol),
        );
}

// `quat_nlerp` and `quat_slerp`.

// 45° and 30° about +z: (0, 0, sin(22.5°), cos(22.5°)) and
// (0, 0, sin(15°), cos(15°)).
const eighth_z = vec4f(0.0, 0.0, 0.3826834323650898, 0.9238795325112867);
const twelfth_z = vec4f(0.0, 0.0, 0.25881904510252074, 0.9659258262890683);

@expects(vec4<bool>(true))
fn test_quat_nlerp() -> vec4<bool> {
    // Halfway between two rotations, nlerp and slerp agree. The far
    // representative `-quarter_z` gives the same rotation.
    return vec4(
            approx_eq_abs_vec4f(quat_nlerp(quat_identity, quarter_z, 0.0), quat_identity, tol),
            approx_eq_abs_vec4f(quat_nlerp(quat_identity, quarter_z, 1.0), quarter_z, tol),
            approx_eq_abs_vec4f(quat_nlerp(quat_identity, quarter_z, 0.5), eighth_z, tol),
            approx_eq_abs_vec4f(quat_nlerp(quat_identity, -quarter_z, 0.5), eighth_z, tol),
        );
}

// `sin` error of 2^-11 in each weight, divided by sin(pi/4), plus rounding.
const slerp_tol = 0.0015;

@expects(vec3<bool>(true))
fn test_quat_slerp() -> vec3<bool> {
    // A third of the way from the identity to a quarter turn is a twelfth of a
    // turn; nlerp would give (0, 0, 0.2527, 0.9675) instead.
    return vec3(
            approx_eq_abs_vec4f(
                quat_slerp(quat_identity, quarter_z, 0.3333333333333333),
                twelfth_z,
                slerp_tol,
            ),
            approx_eq_abs_vec4f(
                quat_slerp(quat_identity, -quarter_z, 0.3333333333333333),
                twelfth_z,
                slerp_tol,
            ),
            approx_eq_abs_vec4f(quat_slerp(quat_identity, quarter_z, 1.0), quarter_z, slerp_tol),
        );
}

@expects(true)
fn test_quat_slerp_small_angle() -> bool {
    // The sine of the angle, about 1e-5, is below 2^-12, so the result is the
    // normalized midpoint.
    let b = vec4f(0.0, 0.0, 0.00001, 0.99999999995);
    return approx_eq_abs_vec4f(
            quat_slerp(quat_identity, b, 0.5),
            vec4f(0.0, 0.0, 0.000005, 1.0),
            tol,
        );
}

// `quat_from_to`.

@expects(vec3<bool>(true))
fn test_quat_from_to() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                quat_from_to(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 1.0, 0.0)),
                quarter_z,
                tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_to(vec3f(0.0, 0.0, 1.0), vec3f(0.0, 0.0, 1.0)),
                quat_identity,
                tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_to(vec3f(0.0, 0.6, 0.8), vec3f(0.0, 0.8, 0.6)),
                vec4f(-0.1414213562373095, 0.0, 0.0, 0.9899494936611665),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_quat_from_to_obtuse_and_opposite() -> vec2<bool> {
    // A 120° turn about +z; and opposite vectors, which give a half turn about
    // the second column of orthonormal_basis(+x), +y.
    return vec2(
            approx_eq_abs_vec4f(
                quat_from_to(vec3f(1.0, 0.0, 0.0), vec3f(-0.5, 0.8660254037844386, 0.0)),
                vec4f(0.0, 0.0, 0.8660254037844386, 0.5),
                tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_to(vec3f(1.0, 0.0, 0.0), vec3f(-1.0, 0.0, 0.0)),
                vec4f(0.0, 1.0, 0.0, 0.0),
                tol,
            ),
        );
}

// Returns true when rotating `start` by `quat_from_to(start, goal)` lands on
// `goal` to within `tol`: a few ULP, plus the inputs' length mismatch, which is
// at most about 2^-24 below.
fn lands_on(start: vec3f, goal: vec3f) -> bool {
    return approx_eq_abs_vec3f(quat_rotate(quat_from_to(start, goal), start), goal, tol);
}

@expects(vec4<bool>(true))
fn test_quat_from_to_nearly_opposite() -> vec4<bool> {
    // Goals about 2^-24, 2^-13 and 2^-6 radians from -x, each turned toward +y.
    // A halfway-vector construction loses the first two to rounding: it turns
    // +x a quarter turn to +y, or drops the y component.
    let start = vec3f(1.0, 0.0, 0.0);
    // A general direction whose cross product with `goal` is below its own
    // rounding error; the axis must stay perpendicular to `start`.
    let general_start = vec3f(-0.8567159175872803, 0.39585408568382263, -0.3306620717048645);
    let general_goal = vec3f(0.8567159175872803, -0.39585405588150024, 0.3306621015071869);
    return vec4(
            lands_on(start, vec3f(-0.9999999403953552, 5.960464477539063e-8, 0.0)),
            lands_on(start, vec3f(-1.0, 0.0001220703125, 0.0)),
            lands_on(start, vec3f(-0.9998779321710066, 0.015624364224883372, 0.0)),
            lands_on(general_start, general_goal),
        );
}

// Rotation vectors. Reference values use the `math` module of Python 3.14.8
// in double precision.
// - For a turn of `a` radians about a unit axis, the quaternion is
//   `(axis * sin(a / 2), cos(a / 2))`.
// - To recover the shortest turn, negate the quaternion if `w` is negative.
//   Multiply the unit axis by `2 * atan2(length(xyz), w)`.

// Allow a few rounding steps in the small-angle approximations. An absolute
// error of 2.5e-7 is about 4 ULP from 0.5 to just below 1 and 8 ULP from
// 0.25 to just below 0.5.
const series_tol = 0.00000025;

// `quat_from_rotation_vector`.

@expects(vec4f(0.0, 0.0, 0.0, 1.0))
fn test_quat_from_rotation_vector_zero() -> vec4f {
    return quat_from_rotation_vector(vec3f(0.0));
}

@expects(vec3<bool>(true))
fn test_quat_from_rotation_vector_up_to_one_radian() -> vec3<bool> {
    // Check the upper limit of the small-angle approximation at 1 radian,
    // then a 0.75-radian turn about a diagonal axis and 0.5 radians about -y.
    return vec3(
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(vec3f(1.0, 0.0, 0.0)),
                vec4f(0.479425538604203, 0.0, 0.0, 0.8775825618903728),
                series_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(vec3f(0.25, -0.5, 0.5)),
                vec4f(
                    0.12209084302868252,
                    -0.24418168605736504,
                    0.24418168605736504,
                    0.9305076219123143,
                ),
                series_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(vec3f(0.0, -0.5, 0.0)),
                vec4f(0.0, -0.24740395925452294, 0.0, 0.9689124217106447),
                series_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_quat_from_rotation_vector_tiny() -> vec4<bool> {
    // At these angles, `xyz` rounds to half the input and `w` rounds to 1.
    // Use relative error so even a turn of 1e-18 radians must survive.
    // An absolute tolerance of 1e-6 would accept zero for that turn.
    let micro = quat_from_rotation_vector(vec3f(0.000003, -0.000004, 0.0));
    let smallest = quat_from_rotation_vector(vec3f(0.0, 1e-18, 0.0));
    return vec4(
            approx_eq_rel_vec3f(micro.xyz, vec3f(0.0000015, -0.000002, 0.0), tol),
            micro.w == 1.0,
            approx_eq_rel_vec3f(smallest.xyz, vec3f(0.0, 5e-19, 0.0), tol),
            smallest.w == 1.0,
        );
}

@expects(vec4<bool>(true))
fn test_quat_from_rotation_vector_above_one_radian() -> vec4<bool> {
    // Check a quarter turn about +z and a third turn about (1, 1, 1).
    // Three quarters of a turn about +y should give a negative `w`.
    // The last angle is the next `f32` above 1. All four use `trig_tol`
    // to allow for error in `sin` and `cos`.
    let pi = 3.141592653589793;
    return vec4(
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(vec3f(0.0, 0.0, 0.5 * pi)),
                quarter_z,
                trig_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(vec3f(1.2091995761561452)),
                third_turn,
                trig_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(vec3f(0.0, 1.5 * pi, 0.0)),
                vec4f(0.0, h, 0.0, -h),
                trig_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(vec3f(0.0, 0.0, 1.0000001192092896)),
                vec4f(0.0, 0.0, 0.479425590912199, 0.8775825333143822),
                trig_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_quat_from_rotation_vector_unit_length() -> vec2<bool> {
    // For a 3-radian turn about (1, -2, 2), allow for `sin` and `cos`
    // error in the components. Normalization should still bring the
    // length within a few ULP of 1.
    let q = quat_from_rotation_vector(vec3f(1.0, -2.0, 2.0));
    return vec2(
            approx_eq_abs_vec4f(
                q,
                vec4f(
                    0.33249832886801817,
                    -0.6649966577360363,
                    0.6649966577360363,
                    0.0707372016677029,
                ),
                trig_tol,
            ),
            approx_eq_abs_f32(length(q), 1.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_quat_from_rotation_vector_near_full_turn() -> vec4<bool> {
    // Check a full turn from both sides of 2π.
    // - The first length falls 7.8e-9 radians short of 2π. Its half-angle
    //   can still round to the first `f32` above π.
    // - The nearest `f32` to 2π lies just above it.
    // - A length of 10 is well past 2π and should also give a full turn.
    //   Without the limit, `w` would be `cos(5)`, about 0.28.
    // Allow `trig_tol` for the error in `sin` and `cos` in each case. That
    // error may exceed the tiny vector part and reverse it.
    // Check the first quaternion's unit length to within `tol` for rounding.
    let rounds_above = quat_from_rotation_vector(vec3f(0.00311279296875, 6.28318452835083, 0.0));
    let nearest_tau = quat_from_rotation_vector(vec3f(0.0, 0.0, 6.2831854820251465));
    let longer = quat_from_rotation_vector(vec3f(0.0, 0.0, 10.0));
    return vec4(
            approx_eq_abs_vec4f(
                rounds_above,
                vec4f(1.92330155152111e-12, 3.882191547330347e-9, 0.0, -1.0),
                trig_tol,
            ),
            approx_eq_abs_vec4f(nearest_tau, vec4f(0.0, 0.0, 0.0, -1.0), trig_tol),
            approx_eq_abs_vec4f(longer, vec4f(0.0, 0.0, 0.0, -1.0), trig_tol),
            approx_eq_abs_f32(length(rounds_above), 1.0, tol),
        );
}

@expects(vec3<bool>(true))
fn test_quat_from_rotation_vector_matches_axis_angle() -> vec3<bool> {
    // Check that giving the axis and angle separately produces the same
    // quaternion. `quat_from_axis_angle` allows 2^-11 error per component.
    // - At 0.5 radians, the vector conversion adds only a few ULP.
    //   The combined error fits within `trig_tol`.
    // - At 2.5 and 4 radians, it adds up to 2^-10 per component.
    //   The sum of the two bounds is just under 0.0015.
    let axis = vec3f(0.48, -0.6, 0.64);
    return vec3(
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(axis * 0.5),
                quat_from_axis_angle(axis, 0.5),
                trig_tol,
            ),
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(axis * 2.5),
                quat_from_axis_angle(axis, 2.5),
                0.0015,
            ),
            approx_eq_abs_vec4f(
                quat_from_rotation_vector(axis * 4.0),
                quat_from_axis_angle(axis, 4.0),
                0.0015,
            ),
        );
}

// `quat_to_rotation_vector`.

@expects(vec2<bool>(true))
fn test_quat_to_rotation_vector_identity() -> vec2<bool> {
    return vec2(
            all(quat_to_rotation_vector(quat_identity) == vec3f(0.0)),
            all(quat_to_rotation_vector(-quat_identity) == vec3f(0.0)),
        );
}

@expects(vec3<bool>(true))
fn test_quat_to_rotation_vector_small_angles() -> vec3<bool> {
    // The first two quaternions have nonunit length. The first has
    // `length(q.xyz) / abs(q.w)` of 2/9, just below the 1/4 cutoff.
    // The second has negative `w`, so the axis should reverse.
    // The last checks a unit quaternion with all three axis components nonzero.
    return vec3(
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(vec4f(0.0, 0.0, 1.0, 4.5)),
                vec3f(0.0, 0.0, 0.4373378917478839),
                series_tol,
            ),
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(vec4f(0.5, 0.0, -0.75, -7.5)),
                vec3f(-0.1326968650439393, 0.0, 0.19904529756590894),
                series_tol,
            ),
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(
                    vec4f(
                        0.06213443225408996,
                        -0.12426886450817992,
                        0.12426886450817992,
                        0.9824733131012553,
                    ),
                ),
                vec3f(0.125, -0.25, 0.25),
                series_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_quat_to_rotation_vector_tiny() -> vec3<bool> {
    // For tiny turns the result rounds to `2 * q.xyz / q.w`. The last
    // case checks the division with `q.w` equal to 2. Relative error
    // allows for rounding while ruling out zero even at 1e-18.
    return vec3(
            approx_eq_rel_vec3f(
                quat_to_rotation_vector(vec4f(0.0000015, -0.000002, 0.0, 1.0)),
                vec3f(0.000003, -0.000004, 0.0),
                tol,
            ),
            approx_eq_rel_vec3f(
                quat_to_rotation_vector(vec4f(0.0, 1e-18, 0.0, 1.0)),
                vec3f(0.0, 2e-18, 0.0),
                tol,
            ),
            approx_eq_rel_vec3f(
                quat_to_rotation_vector(vec4f(0.0, 0.000003, 0.0, 2.0)),
                vec3f(0.0, 0.000003, 0.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_quat_to_rotation_vector_large_angles() -> vec4<bool> {
    // Both signs of the quarter turn should give the same vector.
    // A third of a turn checks a diagonal axis. The ratio of 2/7 puts
    // the next case just above the 1/4 cutoff. The last checks that
    // negative `w` reverses the axis even when the length is 0.5.
    // Allow `angle_tol` for the error in twice the angle from `atan`.
    let quarter = vec3f(0.0, 0.0, 1.5707963267948966);
    return vec4(
            approx_eq_abs_vec3f(quat_to_rotation_vector(quarter_z), quarter, angle_tol)
            && approx_eq_abs_vec3f(quat_to_rotation_vector(-quarter_z), quarter, angle_tol),
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(third_turn),
                vec3f(1.2091995761561452),
                angle_tol,
            ),
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(vec4f(0.0, 0.0, 1.0, 3.5)),
                vec3f(0.0, 0.0, 0.5565993180102227),
                angle_tol,
            ),
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(vec4f(0.0, 0.0, 0.3, -0.4)),
                vec3f(0.0, 0.0, -1.2870022175865687),
                angle_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_quat_to_rotation_vector_half_turn() -> vec3<bool> {
    // Either direction along y gives the same half turn, and `q` and `-q`
    // should give opposite vectors. At a half-angle of π/2, only a few
    // multiples of 2^-24 radians of rounding error remain, so 1e-6 suffices
    // even after doubling the angle.
    let half = quat_to_rotation_vector(vec4f(0.0, 1.0, 0.0, 0.0));
    let half_negated = quat_to_rotation_vector(vec4f(0.0, -1.0, 0.0, 0.0));
    let y = vec3f(0.0, 3.141592653589793, 0.0);
    return vec3(
            approx_eq_abs_vec3f(half, y, tol) || approx_eq_abs_vec3f(half, -y, tol),
            approx_eq_abs_vec3f(half_negated, y, tol) || approx_eq_abs_vec3f(half_negated, -y, tol),
            approx_eq_abs_vec3f(half_negated, -half, tol),
        );
}

@expects(vec2<bool>(true))
fn test_quat_to_rotation_vector_near_half_turn() -> vec2<bool> {
    // Both quaternions are slightly longer than unit length. Changing
    // `w` from positive to negative should flip the axis from +y to -y
    // while keeping the angle about 2e-4 radians short of π.
    //
    // The half-angle is so close to π/2 that the angle error is only a
    // few multiples of 2^-24 radians. Rounding when scaling the axis to
    // that angle can add about 2e-6, so the test allows 4e-6 per component.
    let near_half_turn_tol = 0.000004;
    return vec2(
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(vec4f(0.0, 1.0, 0.0, 0.0001)),
                vec3f(0.0, 3.1413926535904597, 0.0),
                near_half_turn_tol,
            ),
            approx_eq_abs_vec3f(
                quat_to_rotation_vector(vec4f(0.0, 1.0, 0.0, -0.0001)),
                vec3f(0.0, -3.1413926535904597, 0.0),
                near_half_turn_tol,
            ),
        );
}

// For turns above 1 radian, allow 0.003 radians for both conversions.
// - `sin` and `cos` each contribute at most 2^-11. Together they can shift
//   the half-angle by about 2^-10.5 radians (√2 times 2^-11). Doubling
//   this error gives about 1.4e-3 radians for the rotation angle.
// - Converting back adds up to 5e-4 radians. The remaining allowance
//   covers rounding, including a few ULP in the direction.
const long_round_trip_tol = 0.003;

@expects(vec2<bool>(true))
fn test_quat_rotation_vector_round_trip() -> vec2<bool> {
    // The short turn should come back unchanged within `series_tol`, a few
    // ULP for the small-angle approximations. Three quarters of a turn about
    // +y should come back as a quarter turn about -y. The angle errors
    // from both conversions should fit within `long_round_trip_tol`.
    let short = quat_to_rotation_vector(quat_from_rotation_vector(vec3f(0.125, -0.25, 0.25)));
    let long =
        quat_to_rotation_vector(quat_from_rotation_vector(vec3f(0.0, 4.71238898038469, 0.0)));
    return vec2(
            approx_eq_abs_vec3f(short, vec3f(0.125, -0.25, 0.25), series_tol),
            approx_eq_abs_vec3f(long, vec3f(0.0, -1.5707963267948966, 0.0), long_round_trip_tol),
        );
}

@expects(vec4<bool>(true))
fn test_quat_rotation_vector_round_trip_near_half_turn() -> vec4<bool> {
    // Rounding can put each length on the other side of π.
    // - `above` exceeds π by 7.9e-10 radians but can round below π.
    // - `below` falls short by 3.9e-9 radians but can round above π.
    // Accept the reference quaternion or its negation, with `trig_tol` for
    // `sin` and `cos`. Either sign of `w` is possible here. Check for the
    // original turn or the rest of a full turn about the opposite axis.
    // Allow `long_round_trip_tol` for the angle error in both conversions.
    let above = vec3f(0.0009765625, 3.141592502593994, 0.0);
    let below = vec3f(0.001556396484375, 3.141592264175415, 0.0);
    let q_above = quat_from_rotation_vector(above);
    let q_below = quat_from_rotation_vector(below);
    let back_above = quat_to_rotation_vector(q_above);
    let back_below = quat_to_rotation_vector(q_below);
    return vec4(
            same_rotation(
                q_above,
                vec4f(0.00031084949814856773, 0.9999999516862935, 0.0, -3.9309305238301043e-10),
                trig_tol,
            ),
            same_rotation(
                q_below,
                vec4f(0.0004954163884104641, 0.9999998772812936, 0.0, 1.941096011873965e-9),
                trig_tol,
            ),
            approx_eq_abs_vec3f(back_above, above, long_round_trip_tol) || approx_eq_abs_vec3f(
                back_above,
                vec3f(-0.0009765624995112289, -3.141592501021622, 0.0),
                long_round_trip_tol,
            ),
            approx_eq_abs_vec3f(back_below, below, long_round_trip_tol) || approx_eq_abs_vec3f(
                back_below,
                vec3f(-0.0015563964882216027, -3.141592271939797, 0.0),
                long_round_trip_tol,
            ),
        );
}

// The four unit axes cover +x, a direction in the yz plane and two
// directions with all three components nonzero.
const sweep_axes = array<vec3f, 4>(
        vec3f(1.0, 0.0, 0.0),
        vec3f(0.0, 0.6, -0.8),
        vec3f(0.48, -0.6, 0.64),
        vec3f(-0.6666666666666666, 0.3333333333333333, 0.6666666666666666),
    );

// Check all three `lengths` on each axis in `sweep_axes`. Return true only
// if converting each vector to a quaternion and back changes no component
// by more than `tolerance`.
fn round_trips(lengths: vec3f, tolerance: f32) -> bool {
    var axes = sweep_axes;
    var each_length = lengths;
    var ok = true;
    for(var a = 0u; a < 4u; a++) {
        for(var i = 0u; i < 3u; i++) {
            let v = axes[a] * each_length[i];
            let back = quat_to_rotation_vector(quat_from_rotation_vector(v));
            ok = ok && approx_eq_abs_vec3f(back, v, tolerance);
        }
    }
    return ok;
}

// The next three tests check that each axis and angle survives both conversions.
// Each calls `round_trips` once, because repeated calls to a looping function in
// one shader can fail on Apple Silicon. See "Repeated calls to a looping function
// on Apple Silicon" in `docs/known_issues.md`.

@expects(true)
fn test_quat_rotation_vector_round_trip_up_to_half_radian() -> bool {
    // Allow `series_tol` twice, a few ULP for each small-angle approximation.
    return round_trips(vec3f(0.01, 0.3, 0.48), 2.0 * series_tol);
}

@expects(true)
fn test_quat_rotation_vector_round_trip_up_to_one_radian() -> bool {
    // Allow `angle_tol` for the error in doubling the half-angle from `atan` on
    // the way back.
    return round_trips(vec3f(0.5, 0.75, 0.99), angle_tol);
}

@expects(true)
fn test_quat_rotation_vector_round_trip_above_one_radian() -> bool {
    // `long_round_trip_tol` also covers `sin` and `cos` in the first conversion.
    // Stop at 3 radians to avoid the region near π where the returned axis can
    // reverse.
    return round_trips(vec3f(1.01, 2.0, 3.0), long_round_trip_tol);
}

// `quat_apply_rotation_vector`.

@expects(vec3<bool>(true))
fn test_quat_apply_rotation_vector_order() -> vec3<bool> {
    // Starting from a quarter turn about x, a quarter turn about z gives a
    // third turn about (1, 1, 1). Applying the z turn first would turn about
    // (1, -1, 1) instead. Allow `trig_tol` for `sin` and `cos`.
    // The second case turns 0.75 radians after the third turn. The other
    // order would give (0.7705, 0.2821, 0.4042, 0.4042).
    // A zero vector should leave the orientation unchanged.
    // The last two cases need only a few ULP for rounding.
    let pi = 3.141592653589793;
    return vec3(
            approx_eq_abs_vec4f(
                quat_apply_rotation_vector(quarter_x, vec3f(0.0, 0.0, 0.5 * pi)),
                vec4f(0.5, 0.5, 0.5, 0.5),
                trig_tol,
            ),
            approx_eq_abs_vec4f(
                quat_apply_rotation_vector(third_turn, vec3f(0.25, -0.5, 0.5)),
                vec4f(
                    0.28211754641313336,
                    0.40420838944181586,
                    0.7704809185278635,
                    0.40420838944181586,
                ),
                tol,
            ),
            approx_eq_abs_vec4f(
                quat_apply_rotation_vector(third_turn, vec3f(0.0)),
                third_turn,
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_quat_apply_rotation_vector_removes_drift() -> vec2<bool> {
    // Scale `quarter_x` by 1.001 to make drift visible. After a 0.5-radian
    // turn about +z, both the components and the length should match
    // the result for an unscaled input to within a few ULP.
    let q = quat_apply_rotation_vector(1.001 * quarter_x, vec3f(0.0, 0.0, 0.5));
    return vec2(
            approx_eq_abs_vec4f(
                q,
                vec4f(
                    0.6851245437674768,
                    0.17494101728127348,
                    0.17494101728127348,
                    0.6851245437674768,
                ),
                tol,
            ),
            approx_eq_abs_f32(length(q), 1.0, tol),
        );
}

@expects(vec2<bool>(true))
fn test_quat_apply_rotation_vector_many_small_steps() -> vec2<bool> {
    // 256 turns of π/512 radians about +z make one quarter turn.
    // At about 2^-22 per step, rounding could accumulate to about 6e-5,
    // so allow 1e-4 in the components. Normalizing at each step should
    // keep the length within a few ULP of 1.
    var q = quat_identity;
    for(var step = 0u; step < 256u; step++) {
        q = quat_apply_rotation_vector(q, vec3f(0.0, 0.0, 0.006135923151542565));
    }
    return vec2(approx_eq_abs_vec4f(q, quarter_z, 0.0001), approx_eq_abs_f32(length(q), 1.0, tol));
}
