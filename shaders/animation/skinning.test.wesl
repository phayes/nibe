// Generated from src/shaders/animation/skinning.test.wesl.j2. Do not edit.
import nibe_gpu::animation::skinning::{
    DualQuat,
    affine_rows_blend,
    affine_rows_normal,
    dual_quat_blend,
    dual_quat_from_rigid,
    dual_quat_point,
    dual_quat_to_rigid,
    dual_quat_vector
};
import nibe_gpu::linalg::decomposition::polar_mat3x3f;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::transforms::affine::affine_rows_point;
import nibe_gpu::transforms::quaternion::quat_from_mat3;

// Results are within a few ULP of values below 8 here; 1e-5 allows about
// 20 ULP of 4.
const tol = 0.00001;

// 1/sqrt(2): the sine and cosine of 45°.
const h = 0.7071067811865476;
const no_turn = vec4f(0.0, 0.0, 0.0, 1.0);
const quarter_z = vec4f(0.0, 0.0, h, h);

const identity_rows = mat3x4f(
        vec4f(1.0, 0.0, 0.0, 0.0),
        vec4f(0.0, 1.0, 0.0, 0.0),
        vec4f(0.0, 0.0, 1.0, 0.0),
    );

// A bone for unused slots: all zeros, so it is not a valid motion.
const empty = DualQuat(vec4f(0.0), vec4f(0.0));

fn still() -> DualQuat {
    return DualQuat(no_turn, vec4f(0.0));
}

fn negated(q: DualQuat) -> DualQuat {
    return DualQuat(-q.real, -q.dual);
}

fn near(a: vec3f, b: vec3f) -> bool {
    return approx_eq_abs_vec3f(a, b, tol);
}

// `dual_quat_from_rigid`, `dual_quat_to_rigid`, `dual_quat_point` and
// `dual_quat_vector`.

// A quarter turn about +z, then a move by (1, 2, 3). The dual part is half of
// (1, 2, 3, 0) * (0, 0, h, h) = h * (1 + 2, 2 - 1, 3, -3).
const turn_and_move = DualQuat(quarter_z, vec4f(1.5 * h, 0.5 * h, 1.5 * h, -1.5 * h));

@expects(vec2<bool>(true))
fn test_dual_quat_from_rigid() -> vec2<bool> {
    let q = dual_quat_from_rigid(quarter_z, vec3f(1.0, 2.0, 3.0));
    return vec2(
            approx_eq_abs_vec4f(q.real, turn_and_move.real, tol),
            approx_eq_abs_vec4f(q.dual, turn_and_move.dual, tol),
        );
}

@expects(vec4<bool>(true))
fn test_dual_quat_to_rigid() -> vec4<bool> {
    // The negated dual quaternion is the same motion, so its translation is not
    // negated.
    let rigid = dual_quat_to_rigid(turn_and_move);
    let other_sign = dual_quat_to_rigid(negated(turn_and_move));
    return vec4(
            approx_eq_abs_vec4f(rigid.rotation, quarter_z, tol),
            near(rigid.translation, vec3f(1.0, 2.0, 3.0)),
            rigid.scale == 1.0,
            near(other_sign.translation, vec3f(1.0, 2.0, 3.0)),
        );
}

@expects(vec3<bool>(true))
fn test_dual_quat_point_and_vector() -> vec3<bool> {
    // (1, 0, 0) turns to (0, 1, 0), then moves to (1, 3, 3).
    return vec3(
            near(dual_quat_point(turn_and_move, vec3f(1.0, 0.0, 0.0)), vec3f(1.0, 3.0, 3.0)),
            near(
                dual_quat_point(negated(turn_and_move), vec3f(1.0, 0.0, 0.0)),
                vec3f(1.0, 3.0, 3.0),
            ),
            near(dual_quat_vector(turn_and_move, vec3f(1.0, 0.0, 0.0)), vec3f(0.0, 1.0, 0.0)),
        );
}

// `affine_rows_blend`.

// The transform that only moves by `offset`.
fn move_rows(offset: vec3f) -> mat3x4f {
    return mat3x4f(
            vec4f(1.0, 0.0, 0.0, offset.x),
            vec4f(0.0, 1.0, 0.0, offset.y),
            vec4f(0.0, 0.0, 1.0, offset.z),
        );
}

fn rows_near(a: mat3x4f, b: mat3x4f) -> bool {
    return approx_eq_abs_vec4f(a[0], b[0], tol) && approx_eq_abs_vec4f(a[1], b[1], tol)
        && approx_eq_abs_vec4f(a[2], b[2], tol);
}

@expects(vec2<bool>(true))
fn test_affine_rows_blend_uses_every_bone() -> vec2<bool> {
    // Offsets 8x, 8y, 8z and (8, 8, 8) with weights 1/8, 2/8, 4/8 and 1/8. The
    // second blend has the same weights times 24.
    let bones = array<mat3x4f, 4>(
            move_rows(vec3f(8.0, 0.0, 0.0)),
            move_rows(vec3f(0.0, 8.0, 0.0)),
            move_rows(vec3f(0.0, 0.0, 8.0)),
            move_rows(vec3f(8.0, 8.0, 8.0)),
        );
    let expected = move_rows(vec3f(2.0, 3.0, 5.0));
    return vec2(
            rows_near(affine_rows_blend(bones, vec4f(0.125, 0.25, 0.5, 0.125)), expected),
            rows_near(affine_rows_blend(bones, vec4f(3.0, 6.0, 12.0, 3.0)), expected),
        );
}

@expects(vec2<bool>(true))
fn test_affine_rows_blend_twist_and_scale() -> vec2<bool> {
    // Halfway between no turn and a half turn about z, x and y collapse onto the
    // axis. Halfway between no scale and a scale of (3, 5, 1), it is (2, 3, 1).
    let half_turn = mat3x4f(
            vec4f(-1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, -1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 1.0, 0.0),
        );
    let stretch = mat3x4f(
            vec4f(3.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 5.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 1.0, 0.0),
        );
    let halves = vec4f(0.5, 0.5, 0.0, 0.0);
    let twisted = affine_rows_blend(
            array<mat3x4f, 4>(identity_rows, half_turn, mat3x4f(), mat3x4f()),
            halves,
        );
    let stretched =
        affine_rows_blend(array<mat3x4f, 4>(identity_rows, stretch, mat3x4f(), mat3x4f()), halves);
    return vec2(
            near(affine_rows_point(twisted, vec3f(1.0, 2.0, 5.0)), vec3f(0.0, 0.0, 5.0)),
            near(affine_rows_point(stretched, vec3f(1.0, 1.0, 1.0)), vec3f(2.0, 3.0, 1.0)),
        );
}

@expects(true)
fn test_affine_rows_blend_zero_weights() -> bool {
    let bone = move_rows(vec3f(1.0, 2.0, 3.0));
    let rows = affine_rows_blend(array<mat3x4f, 4>(bone, bone, bone, bone), vec4f(0.0));
    return all(rows[0] == identity_rows[0]) && all(rows[1] == identity_rows[1])
        && all(rows[2] == identity_rows[2]);
}

// `affine_rows_normal`.

@expects(vec4<bool>(true))
fn test_affine_rows_normal() -> vec4<bool> {
    // The translations must have no effect. Doubling x turns the normal
    // (1, 1, 0) to (1, 2, 0)/sqrt(5). The shear x += y turns the plane x = 0
    // into x = y, with normal (1, -1, 0)/sqrt(2). Mirroring in x keeps the
    // normal on the same side of the mirrored surface. Flattening x and y leaves
    // no surface to face along x.
    let stretch = mat3x4f(
            vec4f(2.0, 0.0, 0.0, 5.0),
            vec4f(0.0, 1.0, 0.0, 6.0),
            vec4f(0.0, 0.0, 1.0, 7.0),
        );
    let shear = mat3x4f(
            vec4f(1.0, 1.0, 0.0, 5.0),
            vec4f(0.0, 1.0, 0.0, 6.0),
            vec4f(0.0, 0.0, 1.0, 7.0),
        );
    let mirror = mat3x4f(
            vec4f(-1.0, 0.0, 0.0, 5.0),
            vec4f(0.0, 1.0, 0.0, 6.0),
            vec4f(0.0, 0.0, 1.0, 7.0),
        );
    let flatten = mat3x4f(
            vec4f(0.0, 0.0, 0.0, 5.0),
            vec4f(0.0, 0.0, 0.0, 6.0),
            vec4f(0.0, 0.0, 1.0, 7.0),
        );
    return vec4(
            near(
                affine_rows_normal(stretch, vec3f(1.0, 1.0, 0.0)),
                vec3f(0.4472135954999579, 0.8944271909999159, 0.0),
            ),
            near(affine_rows_normal(shear, vec3f(1.0, 0.0, 0.0)), vec3f(h, -h, 0.0)),
            near(affine_rows_normal(mirror, vec3f(0.6, 0.8, 0.0)), vec3f(-0.6, 0.8, 0.0)),
            all(affine_rows_normal(flatten, vec3f(1.0, 0.0, 0.0)) == vec3f(0.0)),
        );
}

// `dual_quat_blend`.

// A quarter turn about the vertical line through (1, 0), rising by 4. It moves
// the origin to (1, 0, 0) - (0, 1, 0), plus the rise. Halfway from rest it is an
// eighth turn about the same line, rising by 2.
fn screw() -> DualQuat {
    return dual_quat_from_rigid(quarter_z, vec3f(1.0, -1.0, 4.0));
}

// Checks `q` against the halfway screw at a point on its axis, a point 1 away
// from it, and a direction.
fn halfway(q: DualQuat) -> vec3<bool> {
    return vec3(
            near(dual_quat_point(q, vec3f(1.0, 0.0, 0.0)), vec3f(1.0, 0.0, 2.0)),
            near(dual_quat_point(q, vec3f(2.0, 0.0, 1.0)), vec3f(1.7071067811865476, h, 3.0)),
            near(dual_quat_vector(q, vec3f(0.0, 1.0, 0.0)), vec3f(-h, h, 0.0)),
        );
}

@expects(vec3<bool>(true))
fn test_dual_quat_blend_screw() -> vec3<bool> {
    return halfway(
            dual_quat_blend(
                array<DualQuat, 4>(still(), screw(), empty, empty),
                vec4f(0.5, 0.5, 0.0, 0.0),
            ),
        );
}

@expects(vec3<bool>(true))
fn test_dual_quat_blend_opposite_sign() -> vec3<bool> {
    return halfway(
            dual_quat_blend(
                array<DualQuat, 4>(still(), negated(screw()), empty, empty),
                vec4f(0.5, 0.5, 0.0, 0.0),
            ),
        );
}

@expects(vec3<bool>(true))
fn test_dual_quat_blend_ignores_unused_first_bone() -> vec3<bool> {
    // The unused bone is on the same side of both used ones, which are on
    // opposite sides of each other. Taking signs from it would leave them
    // opposed.
    let unused_bone = DualQuat(vec4f(0.0, 0.0, -0.96, 0.28), vec4f(0.0));
    return halfway(
            dual_quat_blend(
                array<DualQuat, 4>(unused_bone, still(), negated(screw()), empty),
                vec4f(0.0, 0.5, 0.5, 0.0),
            ),
        );
}

// Three turns about z, by 0°, 200° and -200°, with the first the heaviest. By
// the shorter way from it the others are 160° turns in opposite directions, so
// they cancel and the blend is no turn. Taking signs from a lighter bone gives
// a different turn. `slot` is where the heaviest bone goes.
fn heaviest_wins(slot: u32) -> bool {
    var bones = array<DualQuat, 4>(empty, empty, empty, empty);
    var weights = vec4f(0.0);
    bones[slot] = still();
    weights[slot] = 0.4;
    bones[(slot + 1u) % 4u] = DualQuat(
            vec4f(0.0, 0.0, 0.984807753012208, -0.17364817766693),
            vec4f(0.0),
        );
    weights[(slot + 1u) % 4u] = 0.3;
    bones[(slot + 2u) % 4u] = DualQuat(
            vec4f(0.0, 0.0, -0.984807753012208, -0.17364817766693),
            vec4f(0.0),
        );
    weights[(slot + 2u) % 4u] = 0.3;
    return near(
            dual_quat_vector(dual_quat_blend(bones, weights), vec3f(1.0, 0.0, 0.0)),
            vec3f(1.0, 0.0, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_dual_quat_blend_signs_follow_heaviest_bone() -> vec4<bool> {
    return vec4(heaviest_wins(0u), heaviest_wins(1u), heaviest_wins(2u), heaviest_wins(3u));
}

@expects(vec4<bool>(true))
fn test_dual_quat_blend_ignores_slot_order() -> vec4<bool> {
    // Turns about z by 0°, 200° and -200° with weights 0.5, 0.3 and 0.2. By the
    // shorter way from the first, the others are -160° and 160°. The blended
    // quaternion is (0, 0, -0.1 sin 80°, 0.5 + 0.5 cos 80°) before it is scaled
    // to unit length, which gives the cosine and sine below.
    let a = still();
    let b = DualQuat(vec4f(0.0, 0.0, 0.984807753012208, -0.17364817766693), vec4f(0.0));
    let c = DualQuat(vec4f(0.0, 0.0, -0.984807753012208, -0.17364817766693), vec4f(0.0));
    let expected = vec3f(0.945215859375457, -0.32644598203242836, 0.0);
    let x = vec3f(1.0, 0.0, 0.0);
    return vec4(
            near(
                dual_quat_vector(
                    dual_quat_blend(array<DualQuat, 4>(a, b, c, empty), vec4f(0.5, 0.3, 0.2, 0.0)),
                    x,
                ),
                expected,
            ),
            near(
                dual_quat_vector(
                    dual_quat_blend(array<DualQuat, 4>(empty, c, b, a), vec4f(0.0, 0.2, 0.3, 0.5)),
                    x,
                ),
                expected,
            ),
            near(
                dual_quat_vector(
                    dual_quat_blend(array<DualQuat, 4>(b, empty, a, c), vec4f(0.3, 0.0, 0.5, 0.2)),
                    x,
                ),
                expected,
            ),
            near(
                dual_quat_vector(
                    dual_quat_blend(array<DualQuat, 4>(c, a, empty, b), vec4f(0.2, 0.5, 0.0, 0.3)),
                    x,
                ),
                expected,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_dual_quat_blend_every_bone_negated() -> vec3<bool> {
    return halfway(
            dual_quat_blend(
                array<DualQuat, 4>(negated(still()), negated(screw()), empty, empty),
                vec4f(0.5, 0.5, 0.0, 0.0),
            ),
        );
}

@expects(vec2<bool>(true))
fn test_dual_quat_blend_weights() -> vec2<bool> {
    // Without turns, the blend averages the offsets: weights 1/8, 2/8, 4/8 and
    // 1/8 of 8x, 8y, 8z and (8, 8, 8).
    let moves = array<DualQuat, 4>(
            dual_quat_from_rigid(no_turn, vec3f(8.0, 0.0, 0.0)),
            dual_quat_from_rigid(no_turn, vec3f(0.0, 8.0, 0.0)),
            dual_quat_from_rigid(no_turn, vec3f(0.0, 0.0, 8.0)),
            dual_quat_from_rigid(no_turn, vec3f(8.0, 8.0, 8.0)),
        );
    // Weights 1 and sqrt(2) give the quaternion (0, 0, 1, 2)/sqrt(5), a turn
    // whose cosine is 0.6 and sine 0.8.
    let turns = array<DualQuat, 4>(still(), DualQuat(quarter_z, vec4f(0.0)), empty, empty);
    return vec2(
            near(
                dual_quat_point(dual_quat_blend(moves, vec4f(3.0, 6.0, 12.0, 3.0)), vec3f(0.0)),
                vec3f(2.0, 3.0, 5.0),
            ),
            near(
                dual_quat_vector(
                    dual_quat_blend(turns, vec4f(1.0, 1.4142135623730951, 0.0, 0.0)),
                    vec3f(1.0, 0.0, 0.0),
                ),
                vec3f(0.6, 0.8, 0.0),
            ),
        );
}

@expects(vec2<bool>(true))
fn test_dual_quat_blend_is_unit() -> vec2<bool> {
    // With unequal weights, the plain weighted sum has a dual part that is not
    // perpendicular to its real part.
    let q = dual_quat_blend(
            array<DualQuat, 4>(still(), screw(), empty, empty),
            vec4f(0.75, 0.25, 0.0, 0.0),
        );
    return vec2(
            approx_eq_abs_f32(dot(q.real, q.real), 1.0, tol),
            approx_eq_abs_f32(dot(q.real, q.dual), 0.0, tol),
        );
}

@expects(vec2<bool>(true))
fn test_dual_quat_blend_zero_weights() -> vec2<bool> {
    let q = dual_quat_blend(array<DualQuat, 4>(screw(), screw(), screw(), screw()), vec4f(0.0));
    return vec2(all(q.real == no_turn), all(q.dual == vec4f(0.0)));
}

// The examples in the module introduction.

struct Vertex {
    position: vec3f,
    normal: vec3f,
}

fn skin_linear(v: Vertex, bones: array<mat3x4f, 4>, weights: vec4f) -> Vertex {
    let rows = affine_rows_blend(bones, weights);
    return Vertex(affine_rows_point(rows, v.position), affine_rows_normal(rows, v.normal));
}

fn skin_rigid(v: Vertex, bones: array<DualQuat, 4>, weights: vec4f) -> Vertex {
    let motion = dual_quat_blend(bones, weights);
    return Vertex(dual_quat_point(motion, v.position), dual_quat_vector(motion, v.normal));
}

@expects(vec4<bool>(true))
fn test_skinning_example() -> vec4<bool> {
    // Halfway through a quarter turn about z, averaging the matrices pulls
    // (2, 0, 0) in to (1, 1, 0), while the rigid blend keeps it 2 from the axis.
    // Both turn the normal by 45°.
    let quarter_rows = mat3x4f(
            vec4f(0.0, -1.0, 0.0, 0.0),
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 1.0, 0.0),
        );
    let palette_rows = array<mat3x4f, 2>(identity_rows, quarter_rows);
    let palette = array<DualQuat, 2>(still(), DualQuat(quarter_z, vec4f(0.0)));
    let v = Vertex(vec3f(2.0, 0.0, 0.0), vec3f(1.0, 0.0, 0.0));
    let weights = vec4f(0.5, 0.5, 0.0, 0.0);
    let linear = skin_linear(
            v,
            array(palette_rows[0], palette_rows[1], palette_rows[0], palette_rows[0]),
            weights,
        );
    let rigid = skin_rigid(v, array(palette[0], palette[1], palette[0], palette[0]), weights);
    return vec4(
            near(linear.position, vec3f(1.0, 1.0, 0.0)),
            near(linear.normal, vec3f(h, h, 0.0)),
            near(rigid.position, vec3f(1.4142135623730951, 1.4142135623730951, 0.0)),
            near(rigid.normal, vec3f(h, h, 0.0)),
        );
}

struct SplitBone {
    scale: mat3x4f,
    motion: DualQuat,
}

fn split_bone(bone: mat3x4f, joint: vec3f) -> SplitBone {
    let parts = polar_mat3x3f(
            transpose(
                mat3x3f(
                    bone[0].xyz,
                    bone[1].xyz,
                    bone[2].xyz,
                ),
            ),
        );

    // Scaling moves a point `p` to `stretch * p + offset`, which keeps the
    // joint in place. `stretch` is symmetric, so its columns are its rows.
    let stretch = parts.stretch;
    let offset = joint - stretch * joint;
    let scale = mat3x4f(
            vec4f(stretch[0], offset.x),
            vec4f(stretch[1], offset.y),
            vec4f(stretch[2], offset.z),
        );

    // The motion then takes the joint to where the whole bone takes it.
    let translation = affine_rows_point(bone, joint) - parts.rotation * joint;
    return SplitBone(scale, dual_quat_from_rigid(quat_from_mat3(parts.rotation), translation));
}

// Skins `v` with an equal mix of two scaled bones, each split about `joint`.
fn skin_split_pair(v: Vertex, a: mat3x4f, b: mat3x4f, joint: vec3f) -> Vertex {
    let split_a = split_bone(a, joint);
    let split_b = split_bone(b, joint);
    let weights = vec4f(0.5, 0.5, 0.0, 0.0);
    let scale = affine_rows_blend(
            array<mat3x4f, 4>(split_a.scale, split_b.scale, mat3x4f(), mat3x4f()),
            weights,
        );
    let motion = dual_quat_blend(
            array<DualQuat, 4>(split_a.motion, split_b.motion, empty, empty),
            weights,
        );
    return Vertex(
            dual_quat_point(motion, affine_rows_point(scale, v.position)),
            dual_quat_vector(motion, affine_rows_normal(scale, v.normal)),
        );
}

@expects(vec2<bool>(true))
fn test_skinning_split_bone() -> vec2<bool> {
    // The bone doubles x, turns a quarter turn about z, then moves by (1, 2, 3).
    // Whatever the joint, blending it with itself takes (1, 1, 0) to (2, 1, 0),
    // (-1, 2, 0) and then (0, 4, 3). The normal (1, 1, 0) becomes (1, 2, 0), then
    // (-2, 1, 0)/sqrt(5).
    let bone = mat3x4f(
            vec4f(0.0, -1.0, 0.0, 1.0),
            vec4f(2.0, 0.0, 0.0, 2.0),
            vec4f(0.0, 0.0, 1.0, 3.0),
        );
    let skinned = skin_split_pair(
            Vertex(vec3f(1.0, 1.0, 0.0), vec3f(1.0, 1.0, 0.0)),
            bone,
            bone,
            vec3f(3.0, -2.0, 1.0),
        );
    return vec2(
            near(skinned.position, vec3f(0.0, 4.0, 3.0)),
            near(skinned.normal, vec3f(-0.8944271909999159, 0.4472135954999579, 0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_skinning_split_bones_keep_joint() -> vec2<bool> {
    // One bone rests. The other doubles and turns a quarter turn about z, both
    // about the shared joint (10, 0, 0): p goes to 2 R p + (10, -20, 0). The
    // joint must stay put. Splitting about the origin would move it to about
    // (11.46, -1.46, 0). A point 1 along x from the joint is scaled by 1.5 and
    // turned by 45° about it.
    let turned = mat3x4f(
            vec4f(0.0, -2.0, 0.0, 10.0),
            vec4f(2.0, 0.0, 0.0, -20.0),
            vec4f(0.0, 0.0, 2.0, 0.0),
        );
    let joint = vec3f(10.0, 0.0, 0.0);
    let at_joint = skin_split_pair(
            Vertex(joint, vec3f(1.0, 0.0, 0.0)),
            identity_rows,
            turned,
            joint,
        );
    let beyond = skin_split_pair(
            Vertex(vec3f(11.0, 0.0, 0.0), vec3f(1.0, 0.0, 0.0)),
            identity_rows,
            turned,
            joint,
        );

    // Terms reach 20, whose ULP is about 2e-6; this allows about 25 of them.
    let joint_tol = 0.00005;
    return vec2(
            approx_eq_abs_vec3f(at_joint.position, joint, joint_tol),
            approx_eq_abs_vec3f(
                beyond.position,
                vec3f(11.0606601717798212, 1.0606601717798212, 0.0),
                joint_tol,
            ),
        );
}
