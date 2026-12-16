// Generated from src/shaders/geom/heightfield.test.wesl.j2. Do not edit.
import nibe_gpu::geom::heightfield::{heightfield_gaussian_curvature, heightfield_mean_curvature};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

fn curvatures(g: vec2f, h: vec3f) -> vec2f {
    return vec2f(heightfield_mean_curvature(g, h), heightfield_gaussian_curvature(g, h));
}

@expects(vec2f(0))
fn test_inclined_plane() -> vec2f {
    return curvatures(vec2f(1, -4), vec3f());
}

// The upper and lower poles of a sphere of radius 2 have opposite
// mean curvature and the same Gaussian curvature.
@expects(true)
fn test_sphere_poles() -> bool {
    let h = vec3f(0.5, 0, 0.5);
    return approx_eq_abs_vec2f(curvatures(vec2f(), h), vec2f(0.5, 0.25), 0.000001)
        && approx_eq_abs_vec2f(curvatures(vec2f(), -h), vec2f(-0.5, 0.25), 0.000001);
}

// At (x,y) = (-4,3) on the upper half of a radius-5 cylinder,
// slope = 4/3, hxx = -25/27. Principal curvatures are -1/5 and 0.
@expects(true)
fn test_tilted_cylinder() -> bool {
    let c = curvatures(vec2f(4.0 / 3.0, 0), vec3f(-25.0 / 27.0, 0, 0));
    return approx_eq_abs_vec2f(c, vec2f(-0.1, 0), 0.000001);
}

// h = 2x + 2z + x² - 3xz - 2z² at the origin. The upward normal
// has y component 1/3. The mixed term contributes 24/54 to the mean.
@expects(true)
fn test_tilted_saddle() -> bool {
    let c = curvatures(vec2f(2), vec3f(2, -3, -4));
    return approx_eq_abs_vec2f(c, vec2f(7.0 / 27.0, -17.0 / 81.0), 0.000001);
}

// Slope 2^40 and Hessian 2^40 I. The squared metric determinant
// exceeds f32, but the curvatures round to 1/2 and 2^-80.
@expects(true)
fn test_steep_surface() -> bool {
    let a = 1099511627776.0;
    let c = curvatures(vec2f(a, 0), vec3f(a, 0, a));
    return abs(c.x - 0.5) < 0.000001 && abs((c.y * a) * a - 1.0) < 0.000001;
}
