// Generated from src/shaders/math/quadratic_roots.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_rel_vec2f;
import nibe_gpu::math::polynomial::{QuadraticRoots, quadratic_roots};

// Four ULP, for the square root, the divisions and the additions between them.
const separate = 0.0000005;

// Whether `found` holds `count` roots equal to `roots`, whose unused components
// are zero. A relative tolerance accepts only zero for an expected zero.
fn matches(found: QuadraticRoots, count: u32, roots: vec2f) -> bool {
    return found.count == count && approx_eq_rel_vec2f(found.roots, roots, separate);
}

// The module example, with an object that starts on the ground or below it.
fn landing_time(height: f32, speed: f32, gravity: f32) -> f32 {
    let hits = quadratic_roots(-0.5 * gravity, speed, height);
    for(var i = 0u; i < hits.count; i++) {
        if hits.roots[i] >= 0.0 {
            return hits.roots[i];
        }
    }
    return -1.0;
}

@expects(true)
fn test_module_example_lands() -> bool {
    // 15 + 10 t - 5 t² = -5 (t - 3) (t + 1).
    return abs(landing_time(15.0, 10.0, 10.0) - 3.0) < 0.000002;
}

@expects(-1.0)
fn test_module_example_never_lands() -> f32 {
    // Thrown from below ground, too slowly to reach it.
    return landing_time(-15.0, 10.0, 10.0);
}

@expects(vec4<bool>(true))
fn test_quadratic_roots_two() -> vec4<bool> {
    return vec4(
            matches(quadratic_roots(1.0, -3.0, 2.0), 2u, vec2f(1.0, 2.0)),
            matches(quadratic_roots(-2.0, -2.0, 24.0), 2u, vec2f(-4.0, 3.0)),
            matches(quadratic_roots(1.0, 0.0, -4.0), 2u, vec2f(-2.0, 2.0)),
            matches(quadratic_roots(2.0, 6.0, 0.0), 2u, vec2f(-3.0, 0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_roots_none() -> vec4<bool> {
    return vec4(
            matches(quadratic_roots(1.0, 0.0, 1.0), 0u, vec2f()),
            matches(quadratic_roots(-1.0, 2.0, -3.0), 0u, vec2f()),
            // The curve clears zero by 1e-4, well beyond the rounding allowance.
            matches(quadratic_roots(1.0, -2.0, 1.0001), 0u, vec2f()),
            matches(quadratic_roots(1.0, 0.0, 8.6736173798840355e-19), 0u, vec2f()),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_roots_double() -> vec4<bool> {
    return vec4(
            matches(quadratic_roots(1.0, -6.0, 9.0), 2u, vec2f(3.0)),
            // The products of these coefficients are inexact.
            matches(quadratic_roots(0.1, 0.2, 0.1), 2u, vec2f(-1.0)),
            // The constant is one ULP too large for a real root.
            matches(quadratic_roots(1.0, -2.0, 1.00000011920928955078125), 2u, vec2f(1.0)),
            matches(quadratic_roots(5.0, 0.0, 0.0), 2u, vec2f()),
        );
}

// Both quadratics have roots one unit apart. The discriminant `b² - 4ac` is 1,
// just above `2^-24 * b²`, so the solver should still report two roots.
@expects(vec2<bool>(true))
fn test_quadratic_roots_close() -> vec2<bool> {
    return vec2(
            matches(quadratic_roots(1.0, -4001.0, 4002000.0), 2u, vec2f(2000.0, 2001.0)),
            matches(quadratic_roots(-1.0, -4001.0, -4002000.0), 2u, vec2f(-2001.0, -2000.0)),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_roots_lower_degree() -> vec4<bool> {
    return vec4(
            matches(quadratic_roots(0.0, 2.0, -6.0), 1u, vec2f(3.0, 0.0)),
            matches(quadratic_roots(0.0, 2.0, 0.0), 1u, vec2f()),
            matches(quadratic_roots(0.0, 0.0, 5.0), 0u, vec2f()),
            matches(quadratic_roots(0.0, 0.0, 0.0), 0u, vec2f()),
        );
}

// The smaller root is about `-c / b`. Subtracting the square root from `b`
// would lose it entirely.
@expects(vec2<bool>(true))
fn test_quadratic_roots_cancellation() -> vec2<bool> {
    return vec2(
            matches(
                quadratic_roots(1.0, 1048576.0, 1.0),
                2u,
                vec2f(-1048576.0, -9.5367431640625e-7),
            ),
            matches(
                quadratic_roots(1.0, -1048576.0, 1.0),
                2u,
                vec2f(9.5367431640625e-7, 1048576.0),
            ),
        );
}

// Coefficients at the ends of the supported range, 2^-60 and 2^60.
@expects(vec4<bool>(true))
fn test_quadratic_roots_extreme_coefficients() -> vec4<bool> {
    let large = 1152921504606846976.0;
    let small = 8.6736173798840355e-19;
    return vec4(
            // A tiny leading coefficient sends one root to 3 × 2^60.
            matches(quadratic_roots(small, -3.0, 6.0), 2u, vec2f(2.0, 3458764513820540928.0)),
            matches(quadratic_roots(0.5 * large, -0.5 * large, -large), 2u, vec2f(-1.0, 2.0)),
            matches(quadratic_roots(small, -3.0 * small, 2.0 * small), 2u, vec2f(1.0, 2.0)),
            matches(
                quadratic_roots(small, large, large),
                2u,
                vec2f(-1329227995784915872903807060280344576.0, -1.0),
            ),
        );
}
