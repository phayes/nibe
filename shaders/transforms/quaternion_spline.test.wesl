// Generated from src/shaders/transforms/quaternion_spline.test.wesl.j2. Do not edit.
import nibe_gpu::transforms::quaternion::{
    quat_apply_rotation_vector,
    quat_catmull_rom,
    quat_catmull_rom_velocity,
    quat_hermite,
    quat_identity,
    quat_mul,
    quat_rotate,
    quat_rotation_vector_between
};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f,
    approx_eq_rel_vec3f
};

// Unless a comment gives a closed form, expected values come from a
// double-precision Python 3.14.8 and NumPy 2.4.4 script. It works with 3x3
// rotation matrices and Rodrigues' formula and uses no quaternion products.

// A few ULP of values no larger than 1.
const tol = 0.000001;

// WGSL's `atan` bound allows an error of 5e-4 radians in the length of a
// rotation vector longer than about 0.49 radians.
const angle_tol = 0.0005;

// Between keys, a rotation can be off by 0.006 radians by WGSL's bounds for
// `sin`, `cos` and `atan`. Half of that applies to a quaternion component. The
// rest allows for errors in the velocities chosen from neighbouring keys.
const between_tol = 0.0035;

// Four unit keys: the identity, a third turn about (1, 1, 1), and two general
// rotations. `key1` to `key2` is a turn of about 1.59 radians.
const key0 = vec4f(0.0, 0.0, 0.0, 1.0);
const key1 = vec4f(0.5, 0.5, 0.5, 0.5);
const key2 = vec4f(0.1, -0.1, 0.7, 0.7);
const key3 = vec4f(-0.5, 0.1, 0.5, 0.7);

const h = 0.7071067811865476;
const pi = 3.141592653589793;

// Returns true when `a` and `b` are the same rotation: equal up to sign.
fn same_rotation(a: vec4f, b: vec4f, tolerance: f32) -> bool {
    return approx_eq_abs_vec4f(a, b, tolerance) || approx_eq_abs_vec4f(a, -b, tolerance);
}

// `quat_rotation_vector_between`.

@expects(vec4<bool>(true))
fn test_quat_rotation_vector_between_general() -> vec4<bool> {
    // The vector is in the outer frame. In the frame of `key1`, the first one
    // would be (-1.559, -0.223, 0.223) instead. Going back reverses it.
    let expected = vec3f(0.22275622815320686, -1.5592935970724462, -0.2227562281532065);
    return vec4(
            approx_eq_abs_vec3f(quat_rotation_vector_between(key1, key2), expected, angle_tol),
            approx_eq_abs_vec3f(quat_rotation_vector_between(key2, key1), -expected, angle_tol),
            approx_eq_abs_vec3f(
                quat_rotation_vector_between(key0, key1),
                vec3f(1.2091995761561454),
                angle_tol,
            ),
            approx_eq_abs_vec3f(
                quat_rotation_vector_between(key1, key0),
                vec3f(-1.2091995761561454),
                angle_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_quat_rotation_vector_between_opposite_signs() -> vec3<bool> {
    // A quaternion and its negation are the same orientation.
    let expected = vec3f(0.22275622815320686, -1.5592935970724462, -0.2227562281532065);
    return vec3(
            approx_eq_abs_vec3f(quat_rotation_vector_between(-key1, key2), expected, angle_tol),
            approx_eq_abs_vec3f(quat_rotation_vector_between(key1, -key2), expected, angle_tol),
            approx_eq_abs_vec3f(quat_rotation_vector_between(-key1, -key2), expected, angle_tol),
        );
}

// Two orientations a few 2^-24 radians or a few 1e-5 radians from `tiny_base`,
// as `f32` bits: `tiny_base`, then `tiny_base` with its first component one ULP
// larger, then a turn of about 5e-5 radians. Reading them from a buffer keeps the
// compiler from working out the results in higher precision.
@group(1) @binding(0)
var<storage, read_write> tiny_keys: array<vec4u>;

@buffer(
    tiny_keys,
    array(
        0x3e3af4bau,
        0x3ebaf4bau,
        0x3f0c378cu,
        0x3f3af4bau,
        0x3e3af4bbu,
        0x3ebaf4bau,
        0x3f0c378cu,
        0x3f3af4bau,
        0x3e3af43fu,
        0x3ebaf1dbu,
        0x3f0c3862u,
        0x3f3af4d9u,
    ),
)
@expects(vec4<bool>(true))
fn test_quat_rotation_vector_between_tiny() -> vec4<bool> {
    // Expected values come from exact rational arithmetic on the stored bits.
    // Computing the product directly in `f32` gives
    // (2.98e-8, 1.49e-8, -1.49e-8) for the first case, off by over a third.
    let base = bitcast<vec4f>(tiny_keys[0]);
    let one_ulp = bitcast<vec4f>(tiny_keys[1]);
    let small = bitcast<vec4f>(tiny_keys[2]);
    return vec4(
            approx_eq_rel_vec3f(
                quat_rotation_vector_between(base, one_ulp),
                vec3f(2.1764538581865576e-08, 1.63234048245776e-08, -1.0882269290932788e-08),
                tol,
            ),
            approx_eq_rel_vec3f(
                quat_rotation_vector_between(base, small),
                vec3f(2.9958888657064856e-05, -4.0008663148686064e-05, 9.946394019621968e-06),
                tol,
            ),
            approx_eq_rel_vec3f(
                quat_rotation_vector_between(-base, small),
                vec3f(2.9958888657064856e-05, -4.0008663148686064e-05, 9.946394019621968e-06),
                tol,
            ),
            all(quat_rotation_vector_between(base, base) == vec3f(0.0))
            && all(quat_rotation_vector_between(base, -base) == vec3f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_quat_rotation_vector_between_near_half_turn() -> vec4<bool> {
    // Turns of 2e-4 radians less and more than π about +y. The second is shorter
    // about -y. The angle error is only a few ULP of π this close to a half
    // turn. At exactly a half turn, negating an input reverses the vector.
    let near_tol = 0.000004;
    let half = quat_rotation_vector_between(quat_identity, vec4f(0.0, 1.0, 0.0, 0.0));
    let half_negated = quat_rotation_vector_between(quat_identity, vec4f(0.0, -1.0, 0.0, 0.0));
    let y = vec3f(0.0, pi, 0.0);
    return vec4(
            approx_eq_abs_vec3f(
                quat_rotation_vector_between(quat_identity, vec4f(0.0, 1.0, 0.0, 0.0001)),
                vec3f(0.0, 3.1413926535904597, 0.0),
                near_tol,
            ),
            approx_eq_abs_vec3f(
                quat_rotation_vector_between(quat_identity, vec4f(0.0, 1.0, 0.0, -0.0001)),
                vec3f(0.0, -3.1413926535904597, 0.0),
                near_tol,
            ),
            approx_eq_abs_vec3f(half, y, near_tol) || approx_eq_abs_vec3f(half, -y, near_tol),
            approx_eq_abs_vec3f(half_negated, -half, near_tol),
        );
}

@expects(vec3<bool>(true))
fn test_quat_rotation_vector_between_applies() -> vec3<bool> {
    // Applying the turn to the first key gives the second.
    return vec3(
            same_rotation(
                quat_apply_rotation_vector(key1, quat_rotation_vector_between(key1, key2)),
                key2,
                between_tol,
            ),
            same_rotation(
                quat_apply_rotation_vector(key2, quat_rotation_vector_between(key2, key3)),
                key3,
                between_tol,
            ),
            same_rotation(
                quat_apply_rotation_vector(key3, quat_rotation_vector_between(key3, key0)),
                key0,
                between_tol,
            ),
        );
}

// `quat_hermite`.

const start_velocity = vec3f(0.5, -1.0, 0.25);
const end_velocity = vec3f(-1.0, 0.5, 2.0);

@expects(vec3<bool>(true))
fn test_quat_hermite_general() -> vec3<bool> {
    return vec3(
            same_rotation(
                quat_hermite(key0, start_velocity, key1, end_velocity, 0.25),
                vec4f(
                    0.1618389129569767,
                    -0.04201864552327827,
                    0.09043507393291518,
                    0.9817658056196709,
                ),
                between_tol,
            ),
            same_rotation(
                quat_hermite(key0, start_velocity, key1, end_velocity, 0.5),
                vec4f(
                    0.39682583598812476,
                    0.058078595411182994,
                    0.276382757221452,
                    0.8733663058293799,
                ),
                between_tol,
            ),
            same_rotation(
                quat_hermite(key0, start_velocity, key1, end_velocity, 0.75),
                vec4f(
                    0.5408561149709606,
                    0.26323335697818007,
                    0.4392435377086939,
                    0.6672690441296285,
                ),
                between_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_quat_hermite_meets_keys() -> vec4<bool> {
    // The keys are met to within a few ULP, including with velocities of 7.8
    // and 9.6 radians, whose partial turns use `sin` and `cos`.
    let fast_start = vec3f(4.0, -6.0, 3.0);
    let fast_end = vec3f(-5.0, 2.0, 8.0);
    return vec4(
            same_rotation(quat_hermite(key1, start_velocity, key2, end_velocity, 0.0), key1, tol),
            same_rotation(quat_hermite(key1, start_velocity, key2, end_velocity, 1.0), key2, tol),
            same_rotation(quat_hermite(key1, fast_start, key2, fast_end, 0.0), key1, tol),
            same_rotation(quat_hermite(key1, fast_start, key2, fast_end, 1.0), key2, tol),
        );
}

@expects(vec3<bool>(true))
fn test_quat_hermite_opposite_signs() -> vec3<bool> {
    // The same turn as at `t` = 0.75 in the general test, whatever the signs.
    let expected = vec4f(
            0.5408561149709606,
            0.26323335697818007,
            0.4392435377086939,
            0.6672690441296285,
        );
    return vec3(
            same_rotation(
                quat_hermite(-key0, start_velocity, key1, end_velocity, 0.75),
                expected,
                between_tol,
            ),
            same_rotation(
                quat_hermite(key0, start_velocity, -key1, end_velocity, 0.75),
                expected,
                between_tol,
            ),
            same_rotation(
                quat_hermite(-key0, start_velocity, -key1, end_velocity, 0.75),
                expected,
                between_tol,
            ),
        );
}

// Angular velocities are measured from orientations at one and two steps of
// 1/64 from a key, combined so that the error falls with the square of the
// step. In double precision this estimate is within 0.0031 of the exact
// velocity for the cases below. Rounding adds under 0.0001.
const velocity_step = 0.015625;
const velocity_tol = 0.005;

// Returns the angular velocity at `at_key`, from orientations one and two steps
// of `step` away. `step` is negative before the key.
fn velocity_estimate(at_key: vec4f, one_step: vec4f, two_steps: vec4f, step: f32) -> vec3f {
    let one = quat_rotation_vector_between(at_key, one_step);
    let two = quat_rotation_vector_between(at_key, two_steps);
    return (4.0 * one - two) / (2.0 * step);
}

@expects(vec2<bool>(true))
fn test_quat_hermite_end_velocities() -> vec2<bool> {
    let step = velocity_step;
    let at_start = velocity_estimate(
            key0,
            quat_hermite(key0, start_velocity, key1, end_velocity, step),
            quat_hermite(key0, start_velocity, key1, end_velocity, 2.0 * step),
            step,
        );
    let at_end = velocity_estimate(
            key1,
            quat_hermite(key0, start_velocity, key1, end_velocity, 1.0 - step),
            quat_hermite(key0, start_velocity, key1, end_velocity, 1.0 - 2.0 * step),
            -step,
        );
    return vec2(
            approx_eq_abs_vec3f(at_start, vec3f(0.5, -1.0, 0.25), velocity_tol),
            approx_eq_abs_vec3f(at_end, vec3f(-1.0, 0.5, 2.0), velocity_tol),
        );
}

@expects(vec3<bool>(true))
fn test_quat_hermite_at_rest() -> vec3<bool> {
    // With no velocity at either end, a quarter turn about +z eases in and out:
    // at `t` = 0.25 the angle is (3 / 16 - 2 / 64) = 0.15625 of the whole. Three
    // quarters of a turn goes the shorter way, as an eighth of a turn about -z
    // at the midpoint.
    let rest = vec3f(0.0);
    let eased = vec4f(0.0, 0.0, 0.1224106751992162, 0.99247953459871);
    return vec3(
            same_rotation(
                quat_hermite(quat_identity, rest, vec4f(0.0, 0.0, h, h), rest, 0.25),
                eased,
                between_tol,
            ),
            same_rotation(
                quat_hermite(quat_identity, rest, vec4f(0.0, 0.0, h, -h), rest, 0.5),
                vec4f(0.0, 0.0, -0.3826834323650898, 0.9238795325112867),
                between_tol,
            ),
            all(quat_hermite(quat_identity, rest, quat_identity, rest, 0.5) == quat_identity),
        );
}

@expects(vec3<bool>(true))
fn test_quat_hermite_steady_spin() -> vec3<bool> {
    // Velocities of 270° about +z over a 270° turn keep that direction, although
    // the shorter way is 90° about -z. Halfway is 135° and a third of the way is
    // 90°. A 450° turn passes 225° halfway.
    let spin = vec3f(0.0, 0.0, 1.5 * pi);
    let fast_spin = vec3f(0.0, 0.0, 2.5 * pi);
    let goal = vec4f(0.0, 0.0, h, -h);
    return vec3(
            same_rotation(
                quat_hermite(quat_identity, spin, goal, spin, 0.5),
                vec4f(0.0, 0.0, 0.9238795325112867, 0.38268343236508984),
                between_tol,
            ),
            same_rotation(
                quat_hermite(quat_identity, spin, goal, spin, 0.3333333333333333),
                vec4f(0.0, 0.0, h, h),
                between_tol,
            ),
            same_rotation(
                quat_hermite(quat_identity, fast_spin, vec4f(0.0, 0.0, h, h), fast_spin, 0.5),
                vec4f(0.0, 0.0, 0.9238795325112867, -0.38268343236508984),
                between_tol,
            ),
        );
}

// `quat_catmull_rom_velocity`.

@expects(vec4<bool>(true))
fn test_quat_catmull_rom_velocity() -> vec4<bool> {
    // The first two cases have keys at times 0, 0.5, 2 and 3, and the third
    // has evenly spaced keys. The last is a steady acceleration about +y, with
    // angle `time^2 / 2`, at times 0.2, 0.6 and 0.8. Its slope at 0.6 is 0.6.
    // These small turns are accurate to a few ULP.
    let accelerating = quat_catmull_rom_velocity(
            vec4f(0.0, 0.009999833334166664, 0.0, 0.9999500004166653),
            vec4f(0.0, 0.08987854919801104, 0.0, 0.9959527330119943),
            vec4f(0.0, 0.15931820661424598, 0.0, 0.9872272833756269),
            0.4,
            0.2,
        );
    return vec4(
            approx_eq_abs_vec3f(
                quat_catmull_rom_velocity(key0, key1, key2, 0.5, 1.5),
                vec3f(1.8509254022597526, 1.553917098055477, 1.7766733262086836),
                4.0 * angle_tol,
            ),
            approx_eq_abs_vec3f(
                quat_catmull_rom_velocity(key1, -key2, key3, 1.5, 1.0),
                vec3f(-0.6407372227001421, -0.7529155327760956, -0.29278128868785436),
                4.0 * angle_tol,
            ),
            approx_eq_abs_vec3f(
                quat_catmull_rom_velocity(key0, key1, key2, 1.0, 1.0),
                vec3f(0.7159779021546762, -0.1750470104581504, 0.49322167400146943),
                angle_tol,
            ),
            approx_eq_abs_vec3f(accelerating, vec3f(0.0, 0.6, 0.0), 4.0 * tol),
        );
}

// The example in the documentation of `quat_catmull_rom_velocity`.
fn animate(q0: vec4f, q1: vec4f, q2: vec4f, q3: vec4f, times: vec4f, time: f32) -> vec4f {
    let spans = times.yzw - times.xyz;
    let v1 = quat_catmull_rom_velocity(q0, q1, q2, spans.x, spans.y);
    let v2 = quat_catmull_rom_velocity(q1, q2, q3, spans.y, spans.z);
    return quat_hermite(q1, v1 * spans.y, q2, v2 * spans.y, (time - times.y) / spans.y);
}

@expects(vec3<bool>(true))
fn test_quat_catmull_rom_velocity_example() -> vec3<bool> {
    let times = vec4f(0.0, 0.5, 2.0, 3.0);
    return vec3(
            same_rotation(
                animate(key0, key1, key2, key3, times, 0.8),
                vec4f(
                    0.5310352998281137,
                    0.5074067937187108,
                    0.6294033216413627,
                    0.2537544378555426,
                ),
                between_tol,
            ),
            same_rotation(
                animate(key0, -key1, key2, key3, times, 1.25),
                vec4f(
                    0.4698153659506916,
                    0.28028071682207234,
                    0.7610264634895471,
                    0.3486473340826172,
                ),
                between_tol,
            ),
            same_rotation(
                animate(key0, key1, key2, -key3, times, 1.7),
                vec4f(
                    0.2712252677063203,
                    -0.0061523888247099106,
                    0.7367204169504683,
                    0.619388431856547,
                ),
                between_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_quat_hermite_velocity_continuous_at_uneven_key() -> vec2<bool> {
    // Segments of 0.5 and 1.5 time units meet at `key1`. The velocity per unit
    // of time on each side must be the one chosen for the key. `velocity_tol`
    // is divided by the shorter segment's length, since the estimate is.
    let expected = vec3f(1.8509254022597526, 1.553917098055477, 1.7766733262086836);
    let step = velocity_step;
    let v1 = quat_catmull_rom_velocity(key0, key1, key2, 0.5, 1.5);
    let v2 = quat_catmull_rom_velocity(key1, key2, key3, 1.5, 1.0);
    let before = velocity_estimate(
            key1,
            quat_hermite(key0, vec3f(0.0), key1, v1 * 0.5, 1.0 - step),
            quat_hermite(key0, vec3f(0.0), key1, v1 * 0.5, 1.0 - 2.0 * step),
            -step * 0.5,
        );
    let after = velocity_estimate(
            key1,
            quat_hermite(key1, v1 * 1.5, key2, v2 * 1.5, step),
            quat_hermite(key1, v1 * 1.5, key2, v2 * 1.5, 2.0 * step),
            step * 1.5,
        );
    return vec2(
            approx_eq_abs_vec3f(before, expected, 2.0 * velocity_tol),
            approx_eq_abs_vec3f(after, expected, 2.0 * velocity_tol),
        );
}

// `quat_catmull_rom`.

@expects(vec4<bool>(true))
fn test_quat_catmull_rom_general() -> vec4<bool> {
    return vec4(
            same_rotation(quat_catmull_rom(key0, key1, key2, key3, 0.0), key1, tol),
            same_rotation(
                quat_catmull_rom(key0, key1, key2, key3, 0.3),
                vec4f(
                    0.45752401536211723,
                    0.38113591468571906,
                    0.6156987814320967,
                    0.5160641437327698,
                ),
                between_tol,
            ),
            same_rotation(
                quat_catmull_rom(-key0, key1, -key2, key3, 0.5),
                vec4f(
                    0.3852020374999464,
                    0.22842909200444214,
                    0.6759462645162061,
                    0.5852659119737823,
                ),
                between_tol,
            ),
            same_rotation(quat_catmull_rom(key0, key1, key2, key3, 1.0), key2, tol),
        );
}

@expects(vec2<bool>(true))
fn test_quat_catmull_rom_single_axis() -> vec2<bool> {
    // Turns of 0, 0.4, 1.4 and 1.7 radians about +x. The scalar Catmull-Rom
    // curve through those angles gives 0.62421875 at 0.25 and 1.18515625 at 0.75.
    let a = vec4f(0.0, 0.0, 0.0, 1.0);
    let b = vec4f(0.19866933079506122, 0.0, 0.0, 0.9800665778412416);
    let c = vec4f(0.644217687237691, 0.0, 0.0, 0.7648421872844885);
    let d = vec4f(0.7512804051402927, 0.0, 0.0, 0.6599831458849822);
    return vec2(
            same_rotation(
                quat_catmull_rom(a, b, c, d, 0.25),
                vec4f(0.3070667849044306, 0.0, 0.0, 0.9516879686160039),
                between_tol,
            ),
            same_rotation(
                quat_catmull_rom(a, b, c, d, 0.75),
                vec4f(0.5585014404885957, 0.0, 0.0, 0.8295035509099183),
                between_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_quat_hermite_sign_continuous() -> vec2<bool> {
    // The quaternion must not change sign within a segment, even when `q1` is on
    // the far side of `q0` or a spin passes a half turn. Between these two
    // times the turn is under 0.1 radians, so the dot product is close to 1.
    let rest = vec3f(0.0);
    let spin = vec3f(0.0, 0.0, 1.5 * pi);
    let goal = vec4f(0.0, 0.0, h, -h);
    return vec2(
            dot(
                quat_hermite(key0, rest, -key1, rest, 0.49),
                quat_hermite(key0, rest, -key1, rest, 0.51),
            ) > 0.99,
            dot(
                quat_hermite(key0, spin, -goal, spin, 0.49),
                quat_hermite(key0, spin, -goal, spin, 0.51),
            ) > 0.99,
        );
}

@expects(vec4<bool>(true))
fn test_quat_hermite_reversible() -> vec4<bool> {
    // From the other end, with the velocities negated, the path is the same. Each
    // side can be off by `between_tol`.
    let fast_start = vec3f(4.0, -6.0, 3.0);
    let fast_end = vec3f(-5.0, 2.0, 8.0);
    return vec4(
            same_rotation(
                quat_hermite(key2, -end_velocity, key1, -start_velocity, 0.75),
                quat_hermite(key1, start_velocity, key2, end_velocity, 0.25),
                2.0 * between_tol,
            ),
            same_rotation(
                quat_hermite(key2, -end_velocity, key1, -start_velocity, 0.5),
                quat_hermite(key1, start_velocity, key2, end_velocity, 0.5),
                2.0 * between_tol,
            ),
            same_rotation(
                quat_hermite(key2, -fast_end, key1, -fast_start, 0.75),
                quat_hermite(key1, fast_start, key2, fast_end, 0.25),
                2.0 * between_tol,
            ),
            same_rotation(
                quat_hermite(key2, -fast_end, key1, -fast_start, 0.375),
                quat_hermite(key1, fast_start, key2, fast_end, 0.625),
                2.0 * between_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_quat_hermite_frame_independent() -> vec3<bool> {
    // Turning the keys and velocities by `key3` turns the whole path by `key3`.
    // Each side can be off by `between_tol`.
    let q0 = quat_mul(key3, key1);
    let q1 = quat_mul(key3, key2);
    let v0 = quat_rotate(key3, start_velocity);
    let v1 = quat_rotate(key3, end_velocity);
    return vec3(
            same_rotation(
                quat_hermite(q0, v0, q1, v1, 0.25),
                quat_mul(key3, quat_hermite(key1, start_velocity, key2, end_velocity, 0.25)),
                2.0 * between_tol,
            ),
            same_rotation(
                quat_hermite(q0, v0, q1, v1, 0.5),
                quat_mul(key3, quat_hermite(key1, start_velocity, key2, end_velocity, 0.5)),
                2.0 * between_tol,
            ),
            same_rotation(
                quat_hermite(q0, v0, q1, v1, 0.75),
                quat_mul(key3, quat_hermite(key1, start_velocity, key2, end_velocity, 0.75)),
                2.0 * between_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_quat_splines_equal_keys_stay_still() -> vec4<bool> {
    // Equal keys, with either sign, give no turn and no velocity.
    let rest = vec3f(0.0);
    return vec4(
            same_rotation(quat_hermite(key2, rest, key2, rest, 0.3), key2, tol),
            same_rotation(quat_hermite(key2, rest, -key2, rest, 0.7), key2, tol),
            same_rotation(quat_catmull_rom(key2, -key2, key2, -key2, 0.4), key2, tol),
            approx_eq_abs_vec3f(quat_catmull_rom_velocity(key2, -key2, key2, 0.5, 1.5), rest, tol),
        );
}

// Returns true when no step of 1/256 in `t` changes the quaternion by more than
// `limit`.
fn moves_smoothly(q0: vec4f, v0: vec3f, q1: vec4f, v1: vec3f, limit: f32) -> bool {
    var largest = 0.0;
    var previous = quat_hermite(q0, v0, q1, v1, 0.0);
    for(var i = 1u; i <= 256u; i++) {
        let current = quat_hermite(q0, v0, q1, v1, f32(i) / 256.0);
        largest = max(largest, length(current - previous));
        previous = current;
    }
    return largest <= limit;
}

// In double precision the largest steps in the next three tests are 0.0059,
// 0.0331 and 0.0357. Each test calls the loop once, because Metal can give wrong
// results when a test calls a looping helper several times.

@expects(true)
fn test_quat_hermite_small_steps() -> bool {
    return moves_smoothly(key0, start_velocity, key1, end_velocity, 0.01);
}

@expects(true)
fn test_quat_hermite_small_steps_opposite_spins() -> bool {
    // Close to the velocity limit of 6π, in opposite directions about one axis.
    return moves_smoothly(
            key0,
            vec3f(0.0, 0.0, 17.0),
            vec4f(0.0, 0.0, h, h),
            vec3f(0.0, 0.0, -17.0),
            0.04,
        );
}

@expects(true)
fn test_quat_hermite_small_steps_different_axes() -> bool {
    // Close to the velocity limit of 6π, about different axes.
    return moves_smoothly(key1, vec3f(4.0, -16.0, 8.0), key2, vec3f(-9.0, 2.0, 15.0), 0.04);
}

@expects(true)
fn test_quat_hermite_unit_length() -> bool {
    // Products of the partial turns must not drift from unit length.
    let fast_start = vec3f(4.0, -6.0, 3.0);
    let fast_end = vec3f(-5.0, 2.0, 8.0);
    var ok = true;
    for(var i = 0u; i <= 16u; i++) {
        let q = quat_hermite(key1, fast_start, key2, fast_end, f32(i) / 16.0);
        ok = ok && approx_eq_abs_f32(length(q), 1.0, tol);
    }
    return ok;
}
