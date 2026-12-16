// Generated from src/shaders/diff/one_sided.test.wesl.j2. Do not edit.
import nibe_gpu::diff::stencil::{backward_derivative_f32, forward_derivative_f32};

import nibe_gpu::diff::stencil::{backward_derivative_vec2f, forward_derivative_vec2f};

import nibe_gpu::diff::stencil::{backward_derivative_vec3f, forward_derivative_vec3f};

import nibe_gpu::diff::stencil::{backward_derivative_vec4f, forward_derivative_vec4f};

// The two endpoints of [0, 4] have different slopes and share the middle sample.
fn quadratic(x: f32) -> vec4f {
    return vec4f(7.0) + x * vec4f(-3.0, 2.0, 5.0, -1.0) + x * x * vec4f(2.0, -1.0, 3.0, -4.0);
}

@expects(vec4f(-3.0, 2.0, 5.0, -1.0).x)
fn test_forward_derivative_f32() -> f32 {
    return forward_derivative_f32(quadratic(0.0).x, quadratic(2.0).x, quadratic(4.0).x, 2.0);
}

@expects(vec4f(13.0, -6.0, 29.0, -33.0).x)
fn test_backward_derivative_f32() -> f32 {
    return backward_derivative_f32(quadratic(4.0).x, quadratic(2.0).x, quadratic(0.0).x, 2.0);
}

@expects(vec4f(-3.0, 2.0, 5.0, -1.0).xy)
fn test_forward_derivative_vec2f() -> vec2f {
    return forward_derivative_vec2f(quadratic(0.0).xy, quadratic(2.0).xy, quadratic(4.0).xy, 2.0);
}

@expects(vec4f(13.0, -6.0, 29.0, -33.0).xy)
fn test_backward_derivative_vec2f() -> vec2f {
    return backward_derivative_vec2f(quadratic(4.0).xy, quadratic(2.0).xy, quadratic(0.0).xy, 2.0);
}

@expects(vec4f(-3.0, 2.0, 5.0, -1.0).xyz)
fn test_forward_derivative_vec3f() -> vec3f {
    return forward_derivative_vec3f(
            quadratic(0.0).xyz,
            quadratic(2.0).xyz,
            quadratic(4.0).xyz,
            2.0,
        );
}

@expects(vec4f(13.0, -6.0, 29.0, -33.0).xyz)
fn test_backward_derivative_vec3f() -> vec3f {
    return backward_derivative_vec3f(
            quadratic(4.0).xyz,
            quadratic(2.0).xyz,
            quadratic(0.0).xyz,
            2.0,
        );
}

@expects(vec4f(-3.0, 2.0, 5.0, -1.0).xyzw)
fn test_forward_derivative_vec4f() -> vec4f {
    return forward_derivative_vec4f(
            quadratic(0.0).xyzw,
            quadratic(2.0).xyzw,
            quadratic(4.0).xyzw,
            2.0,
        );
}

@expects(vec4f(13.0, -6.0, 29.0, -33.0).xyzw)
fn test_backward_derivative_vec4f() -> vec4f {
    return backward_derivative_vec4f(
            quadratic(4.0).xyzw,
            quadratic(2.0).xyzw,
            quadratic(0.0).xyzw,
            2.0,
        );
}
