// Generated from src/shaders/math/project.test.wesl.j2. Do not edit.
import nibe_gpu::math::vector::{project_vec2f, reject_vec2f};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::math::vector::{project_vec3f, reject_vec3f};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::math::vector::{project_vec4f, reject_vec4f};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

// The cases below have exact dot products and squared lengths. The only
// rounding is in the quotient (or a reciprocal multiply under fast math) and
// the final multiply and subtraction: a few ULP of `|v|`, which is below 8,
// so 4 * 8 * 2^-23 covers it.
const tol = 0.000004;

// `project` and `reject`, `vec2f`.

@expects(vec2<bool>(true))
fn test_project_reject_split_vec2f() -> vec2<bool> {
    let v = vec2f(3.0, -1.0);
    let onto = vec2f(2.0, 2.0);
    return vec2(
            approx_eq_abs_vec2f(project_vec2f(v, onto), vec2f(1.0, 1.0), tol),
            approx_eq_abs_vec2f(reject_vec2f(v, onto), vec2f(2.0, -2.0), tol),
        );
}

@expects(vec2<bool>(true))
fn test_project_reject_perpendicular_vec2f() -> vec2<bool> {
    // `normal` is perpendicular to `onto`: nothing of it lies along `onto`.
    let v = vec2f(1.0, -1.0);
    let onto = vec2f(2.0, 2.0);
    return vec2(
            approx_eq_abs_vec2f(project_vec2f(v, onto), vec2f(0.0), tol),
            approx_eq_abs_vec2f(reject_vec2f(v, onto), v, tol),
        );
}

@expects(vec4<bool>(true))
fn test_project_reject_short_onto_vec2f() -> vec4<bool> {
    // A zero `onto`, and one whose squared length, about 1e-40 per component,
    // is below 2^-126.
    let v = vec2f(3.0, -1.0);
    let tiny = vec2f(0.00000000000000000001, 0.00000000000000000001);
    return vec4(
            all(project_vec2f(v, vec2f(0.0)) == vec2f(0.0)),
            all(reject_vec2f(v, vec2f(0.0)) == v),
            all(project_vec2f(v, tiny) == vec2f(0.0)),
            all(reject_vec2f(v, tiny) == v),
        );
}

// `project` and `reject`, `vec3f`.

@expects(vec2<bool>(true))
fn test_project_reject_split_vec3f() -> vec2<bool> {
    let v = vec3f(5.0, 1.0, 1.0);
    let onto = vec3f(1.0, 2.0, 2.0);
    return vec2(
            approx_eq_abs_vec3f(project_vec3f(v, onto), vec3f(1.0, 2.0, 2.0), tol),
            approx_eq_abs_vec3f(reject_vec3f(v, onto), vec3f(4.0, -1.0, -1.0), tol),
        );
}

@expects(vec2<bool>(true))
fn test_project_reject_perpendicular_vec3f() -> vec2<bool> {
    // `normal` is perpendicular to `onto`: nothing of it lies along `onto`.
    let v = vec3f(2.0, -1.0, 0.0);
    let onto = vec3f(1.0, 2.0, 2.0);
    return vec2(
            approx_eq_abs_vec3f(project_vec3f(v, onto), vec3f(0.0), tol),
            approx_eq_abs_vec3f(reject_vec3f(v, onto), v, tol),
        );
}

@expects(vec4<bool>(true))
fn test_project_reject_short_onto_vec3f() -> vec4<bool> {
    // A zero `onto`, and one whose squared length, about 1e-40 per component,
    // is below 2^-126.
    let v = vec3f(5.0, 1.0, 1.0);
    let tiny = vec3f(0.00000000000000000001, 0.00000000000000000001, 0.00000000000000000001);
    return vec4(
            all(project_vec3f(v, vec3f(0.0)) == vec3f(0.0)),
            all(reject_vec3f(v, vec3f(0.0)) == v),
            all(project_vec3f(v, tiny) == vec3f(0.0)),
            all(reject_vec3f(v, tiny) == v),
        );
}

// `project` and `reject`, `vec4f`.

@expects(vec2<bool>(true))
fn test_project_reject_split_vec4f() -> vec2<bool> {
    let v = vec4f(3.0, -1.0, 2.0, 4.0);
    let onto = vec4f(1.0, 1.0, 1.0, 1.0);
    return vec2(
            approx_eq_abs_vec4f(project_vec4f(v, onto), vec4f(2.0, 2.0, 2.0, 2.0), tol),
            approx_eq_abs_vec4f(reject_vec4f(v, onto), vec4f(1.0, -3.0, 0.0, 2.0), tol),
        );
}

@expects(vec2<bool>(true))
fn test_project_reject_perpendicular_vec4f() -> vec2<bool> {
    // `normal` is perpendicular to `onto`: nothing of it lies along `onto`.
    let v = vec4f(1.0, -1.0, 1.0, -1.0);
    let onto = vec4f(1.0, 1.0, 1.0, 1.0);
    return vec2(
            approx_eq_abs_vec4f(project_vec4f(v, onto), vec4f(0.0), tol),
            approx_eq_abs_vec4f(reject_vec4f(v, onto), v, tol),
        );
}

@expects(vec4<bool>(true))
fn test_project_reject_short_onto_vec4f() -> vec4<bool> {
    // A zero `onto`, and one whose squared length, about 1e-40 per component,
    // is below 2^-126.
    let v = vec4f(3.0, -1.0, 2.0, 4.0);
    let tiny = vec4f(
            0.00000000000000000001,
            0.00000000000000000001,
            0.00000000000000000001,
            0.00000000000000000001,
        );
    return vec4(
            all(project_vec4f(v, vec4f(0.0)) == vec4f(0.0)),
            all(reject_vec4f(v, vec4f(0.0)) == v),
            all(project_vec4f(v, tiny) == vec4f(0.0)),
            all(reject_vec4f(v, tiny) == v),
        );
}
