// Generated from src/shaders/numerics/root_finding.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;
import nibe_gpu::numerics::root_finding::{
    RootBracket,
    root_bracket_best,
    root_bracket_crosses,
    root_bracket_narrow,
    root_bracket_next,
    root_bracket_start
};

// Complete searches. Each test checks that the root is within `tol` of the exact
// one, that the search took at most `steps`, and that it ended with a crossing
// between neighbouring values. Step counts come from a CPU model of the `f32`
// arithmetic. `steps` allows two more than the model, up to the documented limit
// for the bracket, because GPUs round differently.

// Smooth functions: 7, 8 and 10 steps in the model.

@expects(vec3<bool>(true))
fn test_root_cosine() -> vec3<bool> {
    var bracket = root_bracket_start(0.0, 1.0, cos(0.0) - 0.0, cos(1.0) - 1.0);
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, cos(x) - x);
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 0.7390851332151607, 0.0000005),
            steps > 0u && steps <= 9u,
            neighbours && root_bracket_crosses(bracket),
        );
}

@expects(vec3<bool>(true))
fn test_root_falling_reversed_ends() -> vec3<bool> {
    var bracket = root_bracket_start(4.0, 0.0, 2.0 - 4.0 * 4.0, 2.0 - 0.0 * 0.0);
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, 2.0 - x * x);
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 1.4142135623730951, 0.0000003),
            steps > 0u && steps <= 10u,
            neighbours && root_bracket_crosses(bracket),
        );
}

@expects(vec3<bool>(true))
fn test_root_exponential() -> vec3<bool> {
    var bracket = root_bracket_start(0.0, 10.0, exp(0.0) - 5.0, exp(10.0) - 5.0);
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, exp(x) - 5.0);
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 1.6094379124341003, 0.000001),
            steps > 0u && steps <= 12u,
            neighbours && root_bracket_crosses(bracket),
        );
}

// Nearly linear: 4 steps.

@expects(vec3<bool>(true))
fn test_root_nearly_linear() -> vec3<bool> {
    var bracket = root_bracket_start(
            0.0,
            1.0,
            0.001 * 0.0 * 0.0 + 3.0 * 0.0 - 1.0,
            0.001 * 1.0 * 1.0 + 3.0 * 1.0 - 1.0,
        );
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, 0.001 * x * x + 3.0 * x - 1.0);
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 0.33329630452446346, 0.0000001),
            steps > 0u && steps <= 6u,
            neighbours && root_bracket_crosses(bracket),
        );
}

// Steep: a rise over about 1/1000 of the bracket, 15 steps.

@expects(vec3<bool>(true))
fn test_root_steep() -> vec3<bool> {
    var bracket = root_bracket_start(
            0.0,
            1.0,
            tanh(clamp(1000.0 * (0.0 - 0.3), -20.0, 20.0)),
            tanh(clamp(1000.0 * (1.0 - 0.3), -20.0, 20.0)),
        );
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, tanh(clamp(1000.0 * (x - 0.3), -20.0, 20.0)));
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 0.3, 0.0000001),
            steps > 0u && steps <= 17u,
            neighbours && root_bracket_crosses(bracket),
        );
}

// Flat: a triple root, 24 steps, and a root repeated nine times, 13 steps. The
// second underflows to zero up to about 6e-5 from the root, which ends it there.

@expects(vec3<bool>(true))
fn test_root_triple() -> vec3<bool> {
    var bracket = root_bracket_start(
            0.0,
            1.0,
            (0.0 - 0.6) * (0.0 - 0.6) * (0.0 - 0.6),
            (1.0 - 0.6) * (1.0 - 0.6) * (1.0 - 0.6),
        );
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, (x - 0.6) * (x - 0.6) * (x - 0.6));
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 0.6, 0.0000002),
            steps > 0u && steps <= 26u,
            neighbours && root_bracket_crosses(bracket),
        );
}

@expects(vec3<bool>(true))
fn test_root_ninefold() -> vec3<bool> {
    var bracket = root_bracket_start(0.0, 1.0, ninth_power(0.0 - 0.6), ninth_power(1.0 - 0.6));
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, ninth_power(x - 0.6));
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 0.6, 0.0001),
            steps > 0u && steps <= 15u,
            neighbours && root_bracket_crosses(bracket),
        );
}

fn ninth_power(x: f32) -> f32 {
    let cube = x * x * x;
    return cube * cube * cube;
}

// A jump gives interpolation nothing to work with: 26 steps.

@expects(vec3<bool>(true))
fn test_root_jump() -> vec3<bool> {
    var bracket = root_bracket_start(
            0.0,
            1.0,
            select(1.0, -1.0, 0.0 < 0.3),
            select(1.0, -1.0, 1.0 < 0.3),
        );
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, select(1.0, -1.0, x < 0.3));
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 0.3, 0.0000001),
            steps > 0u && steps <= 28u,
            neighbours && root_bracket_crosses(bracket),
        );
}

// Worst cases: the root is far smaller than the bracket, so finding its magnitude
// takes most of the steps. The first takes all 40 steps that a bracket from 0 to
// 1 allows. The second takes 41 of the 42 that any bracket allows.

@expects(vec3<bool>(true))
fn test_root_tiny_in_unit_bracket() -> vec3<bool> {
    var bracket = root_bracket_start(0.0, 1.0, 0.0 * 0.0 - 1e-20, 1.0 * 1.0 - 1e-20);
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, x * x - 1e-20);
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 1e-10, 2e-17),
            steps > 0u && steps <= 40u,
            neighbours && root_bracket_crosses(bracket),
        );
}

@expects(vec3<bool>(true))
fn test_root_small_in_huge_bracket() -> vec3<bool> {
    var bracket = root_bracket_start(
            -1152921504606846976.0,
            1152921504606846976.0,
            rational_sign(-1152921504606846976.0 - 3.0),
            rational_sign(1152921504606846976.0 - 3.0),
        );
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, rational_sign(x - 3.0));
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 3.0, 0.0000005),
            steps > 0u && steps <= 42u,
            neighbours && root_bracket_crosses(bracket),
        );
}

// A bracket that spans zero, constant below it and smooth above: 15 steps. The
// ends keep opposite signs until the search has narrowed to values near 1, which
// must not use up the steps that interpolation needs afterwards. The function is
// problem 14 of Alefeld, Potra and Shi, "Algorithm 748: Enclosing Zeros of
// Continuous Functions", ACM TOMS 21(3), 1995.

@expects(vec3<bool>(true))
fn test_root_smooth_beyond_zero() -> vec3<bool> {
    var bracket = root_bracket_start(
            -1000.0,
            1.5707963267948966,
            select(-1.0, -1000.0 / 1.5 + sin(-1000.0) - 1.0, -1000.0 > 0.0),
            select(
                -1.0,
                1.5707963267948966 / 1.5 + sin(1.5707963267948966) - 1.0,
                1.5707963267948966 > 0.0,
            ),
        );
    var steps = 0u;
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, select(-1.0, x / 1.5 + sin(x) - 1.0, x > 0.0));
        steps++;
    }
    let neighbours = bracket.hi - bracket.lo <= 0.000000125 * max(abs(bracket.lo), abs(bracket.hi));
    return vec3(
            approx_eq_abs_f32(root_bracket_best(bracket), 0.62380651896161243, 0.0005),
            steps > 0u && steps <= 17u,
            neighbours && root_bracket_crosses(bracket),
        );
}

// Rises from -1 to 1 through 0, and is within rounding of them for a large `x`.
fn rational_sign(x: f32) -> f32 {
    return x / (1.0 + abs(x));
}

// The example in the module introduction.

fn cosine_crossing(slope: f32) -> f32 {
    var bracket = root_bracket_start(0.0, 1.0, 1.0, cos(1.0) - slope);
    while bracket.steps_left > 0u {
        let x = root_bracket_next(bracket);
        bracket = root_bracket_narrow(bracket, x, cos(x) - slope * x);
    }
    return root_bracket_best(bracket);
}

@expects(true)
fn test_cosine_crossing_example() -> bool {
    // cos(x) = 2 x. `cos` may be off by 2^-11 in WGSL, which moves the root by
    // less than half of that.
    return approx_eq_abs_f32(cosine_crossing(2.0), 0.45018361129487355, 0.00025);
}

// `root_bracket_start`.

@expects(vec4u(40u, 33u, 42u, 42u))
fn test_start_step_limits() -> vec4u {
    // From 0 to 1 there are 126 * 2^23 + 1 values, from 1 to 2 there are 2^23,
    // and from -2^60 to 2^60 nearly 2^32. The limit is the ceiling of log2 of the
    // count, plus 10. The last bracket spans almost every finite value.
    return vec4u(
            root_bracket_start(0.0, 1.0, -1.0, 1.0).steps_left,
            root_bracket_start(1.0, 2.0, -1.0, 1.0).steps_left,
            root_bracket_start(-1152921504606846976.0, 1152921504606846976.0, -1.0, 1.0).steps_left,
            root_bracket_start(-3e38, 3e38, 1.0, -1.0).steps_left,
        );
}

@expects(vec4<bool>(true))
fn test_start_sorts_ends() -> vec4<bool> {
    let bracket = root_bracket_start(5.0, 2.0, -3.0, 4.0);
    return vec4(bracket.lo == 2.0, bracket.hi == 5.0, bracket.f_lo == 4.0, bracket.f_hi == -3.0);
}

// Returns true when `bracket` is a finished search with its root at `root`.
fn finished_at(bracket: RootBracket, root: f32) -> bool {
    return bracket.steps_left == 0u && bracket.lo == root && bracket.hi == root
        && root_bracket_best(bracket) == root && root_bracket_crosses(bracket);
}

@expects(vec4<bool>(true))
fn test_start_root_at_end() -> vec4<bool> {
    // A root at the lower end, at the upper end, at the upper end given first, and
    // at both.
    return vec4(
            finished_at(root_bracket_start(2.0, 5.0, 0.0, 3.0), 2.0),
            finished_at(root_bracket_start(2.0, 5.0, 3.0, 0.0), 5.0),
            finished_at(root_bracket_start(5.0, 2.0, 0.0, -3.0), 5.0),
            finished_at(root_bracket_start(5.0, 2.0, 0.0, 0.0), 2.0),
        );
}

@expects(vec4<bool>(true))
fn test_start_equal_signs() -> vec4<bool> {
    let above = root_bracket_start(2.0, 5.0, 3.0, 1.0);
    let below = root_bracket_start(2.0, 5.0, -1.0, -3.0);
    return vec4(
            above.steps_left == 0u && !root_bracket_crosses(above),
            root_bracket_best(above) == 5.0,
            below.steps_left == 0u && !root_bracket_crosses(below),
            root_bracket_best(below) == 2.0,
        );
}

@expects(vec4<bool>(true))
fn test_start_nothing_between() -> vec4<bool> {
    // 1 and the next value above it; 0 and the smallest normal value; and equal
    // points, whose values can differ only by mistake. All keep a crossing.
    let next_to_one = root_bracket_start(1.0, 1.00000011920928955078125, -1.0, 2.0);
    let next_to_zero = root_bracket_start(0.0, 1.1754943508222875e-38, 2.0, -1.0);
    let same = root_bracket_start(3.0, 3.0, -1.0, 1.0);
    return vec4(
            next_to_one.steps_left == 0u && root_bracket_best(next_to_one) == 1.0,
            next_to_zero.steps_left == 0u && root_bracket_crosses(next_to_zero),
            same.steps_left == 0u,
            root_bracket_crosses(next_to_one),
        );
}

// `root_bracket_next`.

@expects(vec3<bool>(true))
fn test_next_first_step_and_last_gap() -> vec3<bool> {
    // The first step goes to the middle. With one value left between the ends,
    // that value is the only choice, on either side of 0 too.
    let last = root_bracket_next(root_bracket_start(1.0, 1.0000002384185791015625, -1.0, 1000.0));
    let across_zero = root_bracket_next(
            root_bracket_start(-1.1754943508222875e-38, 1.1754943508222875e-38, -1.0, 1000.0),
        );
    return vec3(
            approx_eq_abs_f32(
                root_bracket_next(root_bracket_start(2.0, 6.0, -1.0, 1000.0)),
                4.0,
                0.000001,
            ),
            last == 1.00000011920928955078125,
            across_zero == 0.0,
        );
}

// `root_bracket_narrow`.

@expects(vec4<bool>(true))
fn test_narrow_keeps_crossing() -> vec4<bool> {
    // A falling function: a positive value replaces the lower end and a negative
    // one the upper end. The limit from 0 to 8 is 41, one less after each step.
    let start = root_bracket_start(0.0, 8.0, 5.0, -5.0);
    let low = root_bracket_narrow(start, 3.0, 2.0);
    let high = root_bracket_narrow(start, 3.0, -2.0);
    return vec4(
            all(vec4f(low.lo, low.hi, low.f_lo, low.f_hi) == vec4f(3.0, 8.0, 2.0, -5.0)),
            all(vec4f(high.lo, high.hi, high.f_lo, high.f_hi) == vec4f(0.0, 3.0, 5.0, -2.0)),
            low.replaced == 0.0 && low.f_replaced == 5.0 && high.replaced == 8.0
            && high.f_replaced == -5.0,
            start.steps_left == 41u && low.steps_left == 40u && high.steps_left == 40u,
        );
}

@expects(vec2<bool>(true))
fn test_narrow_to_exact_root() -> vec2<bool> {
    // An exact zero ends the search, whichever way the function runs.
    return vec2(
            finished_at(
                root_bracket_narrow(root_bracket_start(0.0, 8.0, 5.0, -5.0), 3.0, 0.0),
                3.0,
            ),
            finished_at(
                root_bracket_narrow(root_bracket_start(0.0, 8.0, -5.0, 5.0), 3.0, 0.0),
                3.0,
            ),
        );
}
