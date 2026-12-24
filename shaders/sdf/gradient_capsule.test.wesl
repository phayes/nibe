// Generated from src/shaders/sdf/gradient_capsule.test.wesl.j2. Do not edit.
// For each hand calculation, subtract the radius from the offset length
// to get the signed distance. At or above the cutoff, divide the offset
// by its length to get the gradient. Right triangles with integer sides
// give simple fractions for the gradient components.
//
// The largest offset has length 7, where one `f32` step is about 4.8e-7.
// An absolute tolerance of 4e-6 allows about eight such steps for the square
// root and subtraction. The on-segment cases have exact results.
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec3f, approx_eq_abs_vec4f};
import nibe_gpu::sdf::gradient::{sdf_capsule_grad_2d, sdf_capsule_grad_3d};

const tolerance = 0.000004;

// The segment runs from (0, 0) to (4, 0) along x. Above its middle, the
// distance is 3 - 1 = 2. Past either end, the offsets ±(3, 4) have length 5,
// so the distance is 4 and the gradients are ±(3/5, 4/5). Half a unit below
// the segment, the point is inside and the gradient points down.
@expects(vec4<bool>(true))
fn test_sdf_capsule_grad_2d() -> vec4<bool> {
    let a = vec2f(0.0);
    let b = vec2f(4.0, 0.0);
    return vec4(
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(vec2f(2.0, 3.0), a, b, 1.0),
                vec3f(2.0, 0.0, 1.0),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(vec2f(7.0, 4.0), a, b, 1.0),
                vec3f(4.0, 0.6, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(vec2f(-3.0, -4.0), a, b, 1.0),
                vec3f(4.0, -0.6, -0.8),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(vec2f(1.0, -0.5), a, b, 1.0),
                vec3f(-0.5, 0.0, -1.0),
                tolerance,
            ),
        );
}

// The segment from (0, 0) to (3, 4) has unit normal (-4/5, 3/5). Moving
// 2.5 units along it from the midpoint gives (-0.5, 3.5). The distance is
// 2.5 - 0.5 = 2 in either endpoint order.
@expects(vec2<bool>(true))
fn test_sdf_capsule_grad_slanted_2d() -> vec2<bool> {
    let point = vec2f(-0.5, 3.5);
    let expected = vec3f(2.0, -0.8, 0.6);
    return vec2(
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(point, vec2f(0.0), vec2f(3.0, 4.0), 0.5),
                expected,
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(point, vec2f(3.0, 4.0), vec2f(0.0), 0.5),
                expected,
                tolerance,
            ),
        );
}

// The segment runs from (1, 0, 0) to (1, 0, 4) along z. The side offset
// (3, 4, 0) has length 5 and the end offsets ±(2, 3, 6) have length 7.
// Subtracting the radius of 1 gives 4 and 6. Inside, the distance is
// 0.25 - 1 = -0.75 and the gradient points along negative y.
@expects(vec4<bool>(true))
fn test_sdf_capsule_grad_3d() -> vec4<bool> {
    let a = vec3f(1.0, 0.0, 0.0);
    let b = vec3f(1.0, 0.0, 4.0);
    return vec4(
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(4.0, 4.0, 3.0), a, b, 1.0),
                vec4f(4.0, 0.6, 0.8, 0.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(3.0, 3.0, 10.0), a, b, 1.0),
                vec4f(6.0, 2.0 / 7.0, 3.0 / 7.0, 6.0 / 7.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(-1.0, -3.0, -6.0), a, b, 1.0),
                vec4f(6.0, -2.0 / 7.0, -3.0 / 7.0, -6.0 / 7.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(1.0, -0.25, 2.0), a, b, 1.0),
                vec4f(-0.75, 0.0, -1.0, 0.0),
                tolerance,
            ),
        );
}

// A quarter of the way along either segment, the offset is exactly zero.
// The signed distance is minus the radius and the gradient is zero.
@expects(vec3f(-1.0, 0.0, 0.0))
fn test_sdf_capsule_grad_on_segment_2d() -> vec3f {
    return sdf_capsule_grad_2d(vec2f(1.0, 0.0), vec2f(0.0), vec2f(4.0, 0.0), 1.0);
}

@expects(vec4f(-1.0, 0.0, 0.0, 0.0))
fn test_sdf_capsule_grad_on_segment_3d() -> vec4f {
    return sdf_capsule_grad_3d(vec3f(0.0, 0.0, 1.0), vec3f(0.0), vec3f(0.0, 0.0, 4.0), 1.0);
}

// The closest point lies exactly a quarter of the way along the segment,
// so rounding leaves the tiny perpendicular offsets intact. At 2^-52 the
// gradient is zero. At 2^-50 it has unit length. These offsets bracket
// the cutoff of 2^-51.
@expects(vec4<bool>(true))
fn test_sdf_capsule_grad_cutoff() -> vec4<bool> {
    let below = 2.220446049250313e-16;
    let above = 8.881784197001252e-16;
    let b2 = vec2f(4.0, 0.0);
    let b3 = vec3f(4.0, 0.0, 0.0);
    return vec4(
            all(
                sdf_capsule_grad_2d(vec2f(1.0, below), vec2f(0.0), b2, 1.0)
                == vec3f(-1.0, 0.0, 0.0),
            ),
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(vec2f(1.0, above), vec2f(0.0), b2, 1.0),
                vec3f(-1.0, 0.0, 1.0),
                tolerance,
            ),
            all(
                sdf_capsule_grad_3d(vec3f(1.0, 0.0, below), vec3f(0.0), b3, 1.0)
                == vec4f(-1.0, 0.0, 0.0, 0.0),
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(1.0, 0.0, above), vec3f(0.0), b3, 1.0),
                vec4f(-1.0, 0.0, 0.0, 1.0),
                tolerance,
            ),
        );
}

// The segment extends 2^25 units to the left of the origin. One unit to
// the right, the distance is 1 - 0.5 = 0.5 and the gradient points along
// positive x, whichever endpoint comes first.
@expects(vec4<bool>(true))
fn test_sdf_capsule_grad_past_end_of_long_segment() -> vec4<bool> {
    let far2 = vec2f(-33554432.0, 0.0);
    let far3 = vec3f(far2, 0.0);
    let expected2 = vec3f(0.5, 1.0, 0.0);
    let expected3 = vec4f(expected2, 0.0);
    return vec4(
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(vec2f(1.0, 0.0), far2, vec2f(0.0), 0.5),
                expected2,
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(vec2f(1.0, 0.0), vec2f(0.0), far2, 0.5),
                expected2,
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(1.0, 0.0, 0.0), far3, vec3f(0.0), 0.5),
                expected3,
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(1.0, 0.0, 0.0), vec3f(0.0), far3, 0.5),
                expected3,
                tolerance,
            ),
        );
}

// With both ends at `a`, the capsule is a circle or sphere centred there.
// The offsets (-3, 4) and (6, -2, 3) have lengths 5 and 7. Subtract the
// radius of 2 to get distances of 3 and 5.
@expects(vec2<bool>(true))
fn test_sdf_capsule_grad_coincident_ends() -> vec2<bool> {
    let a2 = vec2f(1.0, 2.0);
    let a3 = vec3f(1.0, 2.0, 3.0);
    return vec2(
            approx_eq_abs_vec3f(
                sdf_capsule_grad_2d(a2 + vec2f(-3.0, 4.0), a2, a2, 2.0),
                vec3f(3.0, -0.6, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(a3 + vec3f(6.0, -2.0, 3.0), a3, a3, 2.0),
                vec4f(5.0, 6.0 / 7.0, -2.0 / 7.0, 3.0 / 7.0),
                tolerance,
            ),
        );
}

// The nearest point (16777216.5, 16777216.5) rounds to `p` in `f32`.
// The offset (-0.5, -0.5) is exactly representable. Its length is sqrt(1/2),
// so the gradient is (-sqrt(1/2), -sqrt(1/2)), with a zero z component in 3D.
@expects(vec4<bool>(true))
fn test_sdf_capsule_grad_far_from_origin() -> vec4<bool> {
    let p = vec2f(16777216.0, 16777216.0);
    let a = vec2f(16777215.0, 16777218.0);
    let b = vec2f(16777218.0, 16777215.0);
    let z = -16777216.0;
    let expected2 = vec3f(0.707106781 - 0.25, -0.707106781, -0.707106781);
    let expected3 = vec4f(expected2, 0.0);
    return vec4(
            approx_eq_abs_vec3f(sdf_capsule_grad_2d(p, a, b, 0.25), expected2, tolerance),
            approx_eq_abs_vec3f(sdf_capsule_grad_2d(p, b, a, 0.25), expected2, tolerance),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(p, z), vec3f(a, z), vec3f(b, z), 0.25),
                expected3,
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_capsule_grad_3d(vec3f(p, z), vec3f(b, z), vec3f(a, z), 0.25),
                expected3,
                tolerance,
            ),
        );
}
