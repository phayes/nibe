// Generated from src/shaders/noise/gradient_cell.test.wesl.j2. Do not edit.
import nibe_gpu::hash::vector::hash_cell_2d;
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;
import nibe_gpu::noise::gradient::{
    gradient_direction,
    gradient_noise_cell,
    gradient_noise_cell_grad,
    gradient_noise_cell_hessian
};

// Four consecutive (cos, sin) pairs at multiples of pi / 8, rounded to f32.
fn directions(first: u32) -> mat4x2f {
    return mat4x2f(
            gradient_direction(first),
            gradient_direction(first + 1u),
            gradient_direction(first + 2u),
            gradient_direction(first + 3u),
        );
}

@expects(
    mat4x2f(
        vec2f(1.0, 0.0),
        vec2f(0.9238795, 0.38268343),
        vec2f(0.70710677, 0.70710677),
        vec2f(0.38268343, 0.9238795),
    ),
)
fn test_gradient_direction_first_quadrant() -> mat4x2f {
    return directions(0u);
}

@expects(
    mat4x2f(
        vec2f(0.0, 1.0),
        vec2f(-0.38268343, 0.9238795),
        vec2f(-0.70710677, 0.70710677),
        vec2f(-0.9238795, 0.38268343),
    ),
)
fn test_gradient_direction_second_quadrant() -> mat4x2f {
    return directions(4u);
}

@expects(
    mat4x2f(
        vec2f(-1.0, 0.0),
        vec2f(-0.9238795, -0.38268343),
        vec2f(-0.70710677, -0.70710677),
        vec2f(-0.38268343, -0.9238795),
    ),
)
fn test_gradient_direction_third_quadrant() -> mat4x2f {
    return directions(8u);
}

@expects(
    mat4x2f(
        vec2f(0.0, -1.0),
        vec2f(0.38268343, -0.9238795),
        vec2f(0.70710677, -0.70710677),
        vec2f(0.9238795, -0.38268343),
    ),
)
fn test_gradient_direction_fourth_quadrant() -> mat4x2f {
    return directions(12u);
}

@expects(vec4f(1.0, 0.0, 0.9238795, -0.38268343))
fn test_gradient_direction_low_four_bits() -> vec4f {
    return vec4f(gradient_direction(16u), gradient_direction(0xffffffffu));
}

// The four hashes at cell (-4, -1) and seed 1234 select directions 10, 15,
// 1 and 10 in the f64 reference from gradient.test.wesl.j2. Use that
// reference's 4e-6 allowance for rounding the unit vectors and the blend.
@expects(true)
fn test_gradient_noise_cell_from_hashes() -> bool {
    let hashes = vec4u(
            hash_cell_2d(vec2i(-4, -1), 1234u).x,
            hash_cell_2d(vec2i(-3, -1), 1234u).x,
            hash_cell_2d(vec2i(-4, 0), 1234u).x,
            hash_cell_2d(vec2i(-3, 0), 1234u).x,
        );
    let indices = hashes >> vec4u(28u);
    let gradients = mat4x2f(
            gradient_direction(indices.x),
            gradient_direction(indices.y),
            gradient_direction(indices.z),
            gradient_direction(indices.w),
        );
    return approx_eq_abs_f32(
            gradient_noise_cell(vec2f(0.75, 0.125), gradients),
            -0.296908742,
            0.000004,
        );
}

// Unequal lengths catch unintended normalization. The expected values come
// from summing the four ramps independently with weights wx * wy. On each
// axis use 6t^5 - 15t^4 + 10t^3 for the far side and its complement for the
// near side. Differentiate each weighted ramp by the product rule. These
// inputs give dyadic results that fit exactly in f32.
const corners = mat4x2f(vec2f(1.0, 2.0), vec2f(-2.0, 1.0), vec2f(0.0, -1.0), vec2f(3.0, -2.0));

@expects(0.8232421875)
fn test_gradient_noise_cell_value() -> f32 {
    return gradient_noise_cell(vec2f(0.25, 0.5), corners);
}

@expects(vec3f(0.8232421875, -0.02734375, -1.4949951171875))
fn test_gradient_noise_cell_grad() -> vec3f {
    return gradient_noise_cell_grad(vec2f(0.25, 0.5), corners);
}

@expects(vec3f(-2.8125, -6.708984375, -11.25))
fn test_gradient_noise_cell_hessian() -> vec3f {
    return gradient_noise_cell_hessian(vec2f(0.25, 0.5), corners);
}

// The edge at x = 1 in the first cell is x = 0 in its neighbour. The other
// two corners change. Check each side against the same independent values.
const neighbour = mat4x2f(vec2f(-2.0, 1.0), vec2f(0.0), vec2f(3.0, -2.0), vec2f(-1.0, 4.0));

// Here both components of the cross difference between the four gradients
// are nonzero, as are both contributions from the first fade derivatives.
@expects(vec4f(-0.310302734375, -0.310302734375, -0.59979248046875, 1.2109375))
fn test_gradient_noise_cell_neighbour_grad() -> vec4f {
    let p = vec2f(0.5, 0.25);
    return vec4f(gradient_noise_cell(p, neighbour), gradient_noise_cell_grad(p, neighbour));
}

@expects(vec3f(5.1708984375, -10.7666015625, 4.5703125))
fn test_gradient_noise_cell_neighbour_hessian() -> vec3f {
    return gradient_noise_cell_hessian(vec2f(0.5, 0.25), neighbour);
}

@expects(vec4f(0.37939453125, 0.37939453125, -1.482421875, 2.0078125))
fn test_gradient_noise_cell_right_edge() -> vec4f {
    let p = vec2f(1.0, 0.25);
    return vec4f(gradient_noise_cell(p, corners), gradient_noise_cell_grad(p, corners));
}

@expects(vec3f(0.0, 5.2734375, 0.703125))
fn test_gradient_noise_cell_right_edge_hessian() -> vec3f {
    return gradient_noise_cell_hessian(vec2f(1.0, 0.25), corners);
}

@expects(vec4f(0.37939453125, 0.37939453125, -1.482421875, 2.0078125))
fn test_gradient_noise_cell_left_edge() -> vec4f {
    let p = vec2f(0.0, 0.25);
    return vec4f(gradient_noise_cell(p, neighbour), gradient_noise_cell_grad(p, neighbour));
}

@expects(vec3f(0.0, 5.2734375, 0.703125))
fn test_gradient_noise_cell_left_edge_hessian() -> vec3f {
    return gradient_noise_cell_hessian(vec2f(0.0, 0.25), neighbour);
}

@expects(
    mat4x3f(
        vec3f(0.0, 1.0, 2.0),
        vec3f(0.0, -2.0, 1.0),
        vec3f(0.0, 0.0, -1.0),
        vec3f(0.0, 3.0, -2.0),
    ),
)
fn test_gradient_noise_cell_corner_order() -> mat4x3f {
    return mat4x3f(
            gradient_noise_cell_grad(vec2f(0.0, 0.0), corners),
            gradient_noise_cell_grad(vec2f(1.0, 0.0), corners),
            gradient_noise_cell_grad(vec2f(0.0, 1.0), corners),
            gradient_noise_cell_grad(vec2f(1.0, 1.0), corners),
        );
}

@expects(vec3f(0.0))
fn test_gradient_noise_cell_corner_hessian() -> vec3f {
    return gradient_noise_cell_hessian(vec2f(1.0, 1.0), corners);
}

// Both gradients on the sampled edge are (1, 1). Along that edge the value
// is t - fade(t), the normal derivative is 1 and the mixed derivative is 0.
// The opposite corners have gradients of length 2^30. Letting them enter
// the blend and cancel can erase the contributions from the sampled edge.
const large_x = vec2f(1073741824.0, 0.0);
const large_y = vec2f(0.0, 1073741824.0);
const right_edge = mat4x2f(large_x, vec2f(1.0), large_x, vec2f(1.0));
const top_edge = mat4x2f(large_y, large_y, vec2f(1.0), vec2f(1.0));

@expects(vec2f(0.146484375))
fn test_gradient_noise_cell_opposite_corners_value() -> vec2f {
    return vec2f(
            gradient_noise_cell(vec2f(1.0, 0.25), right_edge),
            gradient_noise_cell(vec2f(0.25, 1.0), top_edge),
        );
}

@expects(mat2x3f(vec3f(0.146484375, 1.0, -0.0546875), vec3f(0.146484375, -0.0546875, 1.0)))
fn test_gradient_noise_cell_opposite_corners_grad() -> mat2x3f {
    return mat2x3f(
            gradient_noise_cell_grad(vec2f(1.0, 0.25), right_edge),
            gradient_noise_cell_grad(vec2f(0.25, 1.0), top_edge),
        );
}

@expects(mat2x3f(vec3f(0.0, 0.0, -5.625), vec3f(-5.625, 0.0, 0.0)))
fn test_gradient_noise_cell_opposite_corners_hessian() -> mat2x3f {
    return mat2x3f(
            gradient_noise_cell_hessian(vec2f(1.0, 0.25), right_edge),
            gradient_noise_cell_hessian(vec2f(0.25, 1.0), top_edge),
        );
}
