// Generated from src/shaders/math/cubic_roots.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_rel_vec3f;
import nibe_gpu::math::polynomial::{CubicRoots, cubic_roots};

// Whether `found` holds `count` roots within `tol` of `roots`, relative to each
// root. Unused components must be zero, and so must a root expected to be zero.
fn matches(found: CubicRoots, count: u32, roots: vec3f, tol: f32) -> bool {
    return found.count == count && approx_eq_rel_vec3f(found.roots, roots, tol);
}

// `cubic_roots` contains a loop, so each test calls it once. See the known issue
// about repeated calls to a looping function on Apple Silicon.
//
// Tolerances: 1e-6, about 8 ULP, for separate roots and 2^-10 for double roots.
// Equal triple roots come from the mean of the roots, so they keep 1e-6. Three
// roots that are nearly but not exactly equal need a wider tolerance.

// The two cases named after Kahan come from the trial data in "To Solve a Real
// Cubic Equation", with `N` as 2^11 and 2^22. Their coefficients are exact:
// - `x³ + (1 - N - 1/N) (x² + x) + 1` has the roots -1, `1/N` and `N`.
// - `(N + 1) (x³ - x) - (N - 1) (x² - 1)` has the roots -1, `1 - 2/(N + 1)` and 1.

@expects(true)
fn test_cubic_roots_three() -> bool {
    return matches(cubic_roots(1.0, -6.0, 11.0, -6.0), 3u, vec3f(1.0, 2.0, 3.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_three_negative_leading() -> bool {
    return matches(cubic_roots(-2.0, 16.0, -10.0, -28.0), 3u, vec3f(-1.0, 2.0, 7.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_three_outer_root_low() -> bool {
    return matches(cubic_roots(1.0, -4.0, -11.0, 30.0), 3u, vec3f(-3.0, 2.0, 5.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_one() -> bool {
    return matches(cubic_roots(1.0, -2.0, 1.0, -2.0), 1u, vec3f(2.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_one_monotone() -> bool {
    return matches(cubic_roots(1.0, 0.0, 1.0, -2.0), 1u, vec3f(1.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_one_cube() -> bool {
    return matches(cubic_roots(1.0, 0.0, 0.0, 8.0), 1u, vec3f(-2.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_one_small() -> bool {
    return matches(
            cubic_roots(1.0, 1.0, 1048576.0, 1.0),
            1u,
            vec3f(-9.5367431640625e-7, 0.0, 0.0),
            0.000001,
        );
}

@expects(true)
fn test_cubic_roots_double_low() -> bool {
    return matches(cubic_roots(1.0, -6.0, 9.0, -4.0), 3u, vec3f(1.0, 1.0, 4.0), 0.0009765625);
}

@expects(true)
fn test_cubic_roots_double_high() -> bool {
    return matches(cubic_roots(1.0, -9.0, 24.0, -16.0), 3u, vec3f(1.0, 4.0, 4.0), 0.0009765625);
}

@expects(true)
fn test_cubic_roots_double_inexact() -> bool {
    return matches(cubic_roots(0.1, -0.6, 0.9, -0.4), 3u, vec3f(1.0, 1.0, 4.0), 0.0009765625);
}

@expects(true)
fn test_cubic_roots_near_double_missed() -> bool {
    return matches(
            cubic_roots(1.0, -6.0, 9.0009765625, -4.00390625),
            1u,
            vec3f(4.0, 0.0, 0.0),
            0.000001,
        );
}

@expects(true)
fn test_cubic_roots_nearer_triple() -> bool {
    return matches(
            cubic_roots(1.0, 2.462998390197754, 2.022106409072876, 0.5533751249313354),
            3u,
            vec3f(-0.8247342, -0.8209993, -0.81726489),
            0.0009765625,
        );
}

@expects(true)
fn test_cubic_roots_triple() -> bool {
    return matches(cubic_roots(1.0, -9.0, 27.0, -27.0), 3u, vec3f(3.0, 3.0, 3.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_triple_inexact() -> bool {
    return matches(cubic_roots(0.7, 14.7, 102.9, 240.1), 3u, vec3f(-7.0, -7.0, -7.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_triple_zero() -> bool {
    return matches(cubic_roots(4.0, 0.0, 0.0, 0.0), 3u, vec3f(0.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_no_constant() -> bool {
    return matches(cubic_roots(1.0, 1.0, -2.0, 0.0), 3u, vec3f(-2.0, 0.0, 1.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_no_constant_one() -> bool {
    return matches(cubic_roots(1.0, 0.0, 1.0, 0.0), 1u, vec3f(0.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_quadratic() -> bool {
    return matches(cubic_roots(0.0, 1.0, -3.0, 2.0), 2u, vec3f(1.0, 2.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_quadratic_none() -> bool {
    return matches(cubic_roots(0.0, 1.0, 0.0, 1.0), 0u, vec3f(0.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_linear() -> bool {
    return matches(cubic_roots(0.0, 0.0, 2.0, -6.0), 1u, vec3f(3.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_constant() -> bool {
    return matches(cubic_roots(0.0, 0.0, 0.0, 5.0), 0u, vec3f(0.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_all_zero() -> bool {
    return matches(cubic_roots(0.0, 0.0, 0.0, 0.0), 0u, vec3f(0.0, 0.0, 0.0), 0.000001);
}

@expects(true)
fn test_cubic_roots_wide_spread() -> bool {
    return matches(
            cubic_roots(1.0, -1048577.0, 1048575.0, 1.0),
            3u,
            vec3f(-9.5367431640625e-7, 1.0, 1048576.0),
            0.000001,
        );
}

@expects(true)
fn test_cubic_roots_tiny_leading() -> bool {
    return matches(
            cubic_roots(8.6736173798840355e-19, 1.0, -3.0, 2.0),
            3u,
            vec3f(-1152921504606846976.0, 1.0, 2.0),
            0.000001,
        );
}

@expects(true)
fn test_cubic_roots_largest_root() -> bool {
    return matches(
            cubic_roots(
                8.6736173798840355e-19,
                1152921504606846976.0,
                -1.5 * 1152921504606846976.0,
                0.5 * 1152921504606846976.0,
            ),
            3u,
            vec3f(-1329227995784915872903807060280344576.0, 0.5, 1.0),
            0.000001,
        );
}

@expects(true)
fn test_cubic_roots_smallest_root() -> bool {
    return matches(
            cubic_roots(
                8.6736173798840355e-19,
                -2.0,
                1152921504606846976.0,
                -8.6736173798840355e-19,
            ),
            3u,
            vec3f(7.52316384526264e-37, 1152921504606846976.0, 1152921504606846976.0),
            0.0009765625,
        );
}

@expects(true)
fn test_cubic_roots_kahan_spread() -> bool {
    return matches(
            cubic_roots(1.0, -2047.00048828125, -2047.00048828125, 1.0),
            3u,
            vec3f(-1.0, 0.00048828125, 2048.0),
            0.000001,
        );
}

@expects(true)
fn test_cubic_roots_kahan_close_pair() -> bool {
    return matches(
            cubic_roots(4194305.0, -4194303.0, -4194305.0, 4194303.0),
            3u,
            vec3f(-1.0, 0.99999952316295549, 1.0),
            0.0009765625,
        );
}

// The cubic factors as `(x - 128)(x - 129)(x - 131)`. Changing a coefficient by
// one floating-point step (1 ULP) can move a root by more than 0.01. Rebuild
// the cubic from the returned roots and check each coefficient against the
// documented limit of 12 ULP.
@expects(vec4<bool>(true))
fn test_cubic_roots_near_triple() -> vec4<bool> {
    let found = cubic_roots(1.0, -388.0, 50179.0, -2163072.0);

    // Subtracting 128 exactly shifts the expected roots to 0, 1 and 3. These
    // small values keep rounding errors well below one ULP of each original
    // coefficient.
    let t = found.roots - 128.0;
    let sum = (t.x + t.y + t.z) - 4.0;
    let pairs = (t.x * t.y + t.y * t.z + t.z * t.x) - 3.0;
    let product = t.x * t.y * t.z;

    // Shift back to the original variable. One ULP is 2^-15 for the quadratic
    // coefficient, 2^-8 for the linear coefficient and 2^-2 for the constant.
    return vec4(
            found.count == 3u && t.x < t.y && t.y < t.z,
            abs(sum) <= 12.0 * 0.000030517578125,
            abs(256.0 * sum + pairs) <= 12.0 * 0.00390625,
            abs(16384.0 * sum + 128.0 * pairs + product) <= 12.0 * 0.25,
        );
}

// Kahan's example of the worst case: `(x - 1)³ + 2^-24`, one ULP from a triple
// root. Its only real root is exactly `1 - 2^-8`. The contract also allows three
// roots here. Either way, each must be within 2^-7 of that root, since one ULP
// in a coefficient moves it by 2^-8.
@expects(true)
fn test_cubic_roots_kahan_perturbed_triple() -> bool {
    let found = cubic_roots(1.0, -3.0, 3.0, -0.999999940395355224609375);
    let root = 0.99609375;
    return matches(found, 1u, vec3f(root, 0.0, 0.0), 0.0078125)
        || matches(found, 3u, vec3f(root), 0.0078125);
}

// Each lane solves a cubic with its own three integer roots. The products are
// exact, and the roots are at least 1 apart and at most 12 in magnitude, which
// bounds the effect of rounding on each of them.
@expects(true)
fn test_cubic_roots_integer_sweep(lane: u32) -> bool {
    let low = -1.0 - f32(lane % 7u);
    let middle = 1.0 + f32((lane / 7u) % 5u);
    let high = middle + 1.0 + f32((lane / 35u) % 6u);
    let a = select(2.0, -3.0, lane % 2u == 1u);
    let b = -a * (low + middle + high);
    let c = a * (low * middle + middle * high + high * low);
    let d = -a * low * middle * high;
    return matches(cubic_roots(a, b, c, d), 3u, vec3f(low, middle, high), 0.00001);
}
