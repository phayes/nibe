// Generated from src/shaders/linalg/solve.test.wesl.j2. Do not edit.
import nibe_gpu::linalg::solve::{solve_mat2x2f, solve_mat3x3f, solve_mat4x4f};
import nibe_gpu::hash::float::hash_to_signed_unit_vec4f;
import nibe_gpu::hash::integer::pcg4d;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::math::float::comparison::{approx_eq_rel_vec3f, approx_eq_rel_vec4f};

// Matrices are written as rows, one equation per line, and transposed.

// Returns one of the 24 orders of four items. Any 24 consecutive lanes cover
// them all. Item 3 stays last when `lane % 4` is 3, which leaves the 6 orders of
// the first three.
fn row_order(lane: u32) -> vec4u {
    var order = vec4u(0u, 1u, 2u, 3u);
    let last = lane % 4u;
    order[3] = order[last];
    order[last] = 3u;

    let middle = (lane / 4u) % 3u;
    let moved = order[2];
    order[2] = order[middle];
    order[middle] = moved;

    if (lane / 12u) % 2u == 1u {
        order = order.yxzw;
    }
    return order;
}

// Solves the system with its equations in the order that `lane` selects. Each
// row holds three coefficients and the right side.
fn solve_reordered_mat3x3f(equations: array<vec4f, 3>, lane: u32) -> vec3f {
    var rows = equations;
    let order = row_order(4u * lane + 3u);
    let r0 = rows[order.x];
    let r1 = rows[order.y];
    let r2 = rows[order.z];
    return solve_mat3x3f(
            transpose(
                mat3x3f(
                    r0.xyz,
                    r1.xyz,
                    r2.xyz,
                ),
            ),
            vec3f(r0.w, r1.w, r2.w),
        );
}

// Solves the system with its equations in the order that `lane` selects.
fn solve_reordered_mat4x4f(coefficients: array<vec4f, 4>, right_side: vec4f, lane: u32) -> vec4f {
    var rows = coefficients;
    var right = right_side;
    let order = row_order(lane);
    let m = transpose(
            mat4x4f(
                rows[order.x],
                rows[order.y],
                rows[order.z],
                rows[order.w],
            ),
        );
    return solve_mat4x4f(m, vec4f(right[order.x], right[order.y], right[order.z], right[order.w]));
}

// Reordering the equations must not change the solution. In these systems each
// elimination step has one best pivot, a power of two, so every order gives the
// exact answer. Lanes cover every order, and so every exchange of rows.

@expects(vec2f(3.0, -1.0))
fn test_solve_any_row_order_mat2x2f(lane: u32) -> vec2f {
    var rows = array(vec3f(8.0, 4.0, 20.0), vec3f(4.0, 6.0, 6.0));
    let r0 = rows[lane % 2u];
    let r1 = rows[1u - lane % 2u];
    return solve_mat2x2f(
            transpose(
                mat2x2f(
                    r0.xy,
                    r1.xy,
                ),
            ),
            vec2f(r0.z, r1.z),
        );
}

@expects(vec3f(1.0, 2.0, -3.0))
fn test_solve_any_row_order_mat3x3f(lane: u32) -> vec3f {
    let rows = array(
            vec4f(8.0, 4.0, 0.0, 16.0),
            vec4f(4.0, 6.0, 4.0, 4.0),
            vec4f(-2.0, 1.0, 4.0, -12.0),
        );
    return solve_reordered_mat3x3f(rows, lane);
}

@expects(vec4f(1.0, -2.0, 3.0, 4.0))
fn test_solve_any_row_order_mat4x4f(lane: u32) -> vec4f {
    let rows = array(
            vec4f(8.0, 4.0, 0.0, -8.0),
            vec4f(4.0, 6.0, 4.0, -6.0),
            vec4f(-2.0, 1.0, 4.0, 2.0),
            vec4f(2.0, 0.0, 0.0, 3.0),
        );
    return solve_reordered_mat4x4f(rows, vec4f(-32.0, -20.0, 16.0, 14.0), lane);
}

// Every step meets a zero where elimination without exchanges would divide.

@expects(vec2f(1.0, 2.0))
fn test_solve_zero_pivots_mat2x2f() -> vec2f {
    let m = transpose(
            mat2x2f(
                vec2f(0.0, 2.0),
                vec2f(4.0, 1.0),
            ),
        );
    return solve_mat2x2f(m, vec2f(4.0, 6.0));
}

@expects(vec3f(1.0, 2.0, 3.0))
fn test_solve_zero_pivots_mat3x3f() -> vec3f {
    let m = transpose(
            mat3x3f(
                vec3f(0.0, 0.0, 2.0),
                vec3f(0.0, 4.0, 1.0),
                vec3f(8.0, 2.0, 1.0),
            ),
        );
    return solve_mat3x3f(m, vec3f(6.0, 11.0, 15.0));
}

@expects(vec4f(1.0, 2.0, 3.0, 4.0))
fn test_solve_zero_pivots_mat4x4f() -> vec4f {
    let m = transpose(
            mat4x4f(
                vec4f(0.0, 0.0, 0.0, 2.0),
                vec4f(0.0, 0.0, 4.0, 1.0),
                vec4f(0.0, 8.0, 2.0, 1.0),
                vec4f(2.0, 0.0, 1.0, 0.0),
            ),
        );
    return solve_mat4x4f(m, vec4f(8.0, 16.0, 26.0, 5.0));
}

// 16 x + 2^30 y = 2^30 and x + y = 2 have a solution within 1e-7 of (1, 1). The
// first equation has the larger coefficient of x only because of its units.
// Elimination that starts with it rounds x to 0. The larger systems add
// equations that don't involve these unknowns, and lanes cover every order.

@expects(true)
fn test_solve_mixed_units_mat2x2f() -> bool {
    let big = 1073741824.0;
    let m = transpose(
            mat2x2f(
                vec2f(16.0, big),
                vec2f(1.0, 1.0),
            ),
        );
    return approx_eq_abs_vec2f(solve_mat2x2f(m, vec2f(big, 2.0)), vec2f(1.0), 1e-6);
}

@expects(true)
fn test_solve_mixed_units_mat3x3f(lane: u32) -> bool {
    let big = 1073741824.0;
    let rows = array(
            vec4f(16.0, big, 0.0, big),
            vec4f(1.0, 1.0, 0.0, 2.0),
            vec4f(0.0, 0.0, 1.0, 3.0),
        );
    return approx_eq_abs_vec3f(solve_reordered_mat3x3f(rows, lane), vec3f(1.0, 1.0, 3.0), 1e-6);
}

@expects(true)
fn test_solve_mixed_units_mat4x4f(lane: u32) -> bool {
    let big = 1073741824.0;
    let rows = array(
            vec4f(16.0, big, 0.0, 0.0),
            vec4f(1.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 1.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 1.0),
        );
    let x = solve_reordered_mat4x4f(rows, vec4f(big, 2.0, 3.0, 4.0), lane);
    return approx_eq_abs_vec4f(x, vec4f(1.0, 1.0, 3.0, 4.0), 1e-6);
}

// The same pair of equations in the last two unknowns. In some orders the large
// equation moves to another row in the first step, and its size must move with
// it.

@expects(true)
fn test_solve_mixed_units_after_exchange_mat3x3f(lane: u32) -> bool {
    let big = 1073741824.0;
    let rows = array(
            vec4f(0.0, 16.0, big, big),
            vec4f(0.0, 1.0, 1.0, 2.0),
            vec4f(1.0, 0.0, 0.0, 3.0),
        );
    return approx_eq_abs_vec3f(solve_reordered_mat3x3f(rows, lane), vec3f(3.0, 1.0, 1.0), 1e-6);
}

@expects(true)
fn test_solve_mixed_units_after_exchange_mat4x4f(lane: u32) -> bool {
    let big = 1073741824.0;
    let rows = array(
            vec4f(0.0, 0.0, 16.0, big),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 1.0, 1.0),
            vec4f(2.0, 0.0, 0.0, 0.0),
        );
    let x = solve_reordered_mat4x4f(rows, vec4f(big, 5.0, 2.0, 6.0), lane);
    return approx_eq_abs_vec4f(x, vec4f(3.0, 5.0, 1.0, 1.0), 1e-6);
}

// The exact systems from the row-order tests, with each equation in its own
// units: scaled by a power of two, up to the largest and smallest supported
// entries. The scales cancel, so the solutions stay exact.

@expects(vec2f(3.0, -1.0))
fn test_solve_extreme_units_mat2x2f() -> vec2f {
    let r0 = vec3f(8.0, 4.0, 20.0) * 33554432.0;
    let r1 = vec3f(4.0, 6.0, 6.0) * 9.313225746154785e-10;
    return solve_mat2x2f(
            transpose(
                mat2x2f(
                    r0.xy,
                    r1.xy,
                ),
            ),
            vec2f(r0.z, r1.z),
        );
}

@expects(vec3f(1.0, 2.0, -3.0))
fn test_solve_extreme_units_mat3x3f(lane: u32) -> vec3f {
    let rows = array(
            vec4f(8.0, 4.0, 0.0, 16.0) * 67108864.0,
            vec4f(4.0, 6.0, 4.0, 4.0) * 9.313225746154785e-10,
            vec4f(-2.0, 1.0, 4.0, -12.0) * 0.000244140625,
        );
    return solve_reordered_mat3x3f(rows, lane);
}

@expects(vec4f(1.0, -2.0, 3.0, 4.0))
fn test_solve_extreme_units_mat4x4f(lane: u32) -> vec4f {
    let scale = vec4f(33554432.0, 9.313225746154785e-10, 1.0, 0.000244140625);
    let rows = array(
            vec4f(8.0, 4.0, 0.0, -8.0) * scale.x,
            vec4f(4.0, 6.0, 4.0, -6.0) * scale.y,
            vec4f(-2.0, 1.0, 4.0, 2.0) * scale.z,
            vec4f(2.0, 0.0, 0.0, 3.0) * scale.w,
        );
    return solve_reordered_mat4x4f(rows, vec4f(-32.0, -20.0, 16.0, 14.0) * scale, lane);
}

// Unknowns in very different units: small integer systems whose columns are
// scaled by powers of two, which divides the unknowns by the same powers.

// The rows are (8, 7) and (7, 6) with the second column scaled by 2^12, and the
// solution before scaling is (5, -1). Determinants are exact here. Elimination
// loses about two digits of the second unknown.
@expects(vec2f(5.0, -0.000244140625))
fn test_solve_mixed_unknown_units_mat2x2f() -> vec2f {
    let m = mat2x2f(
            vec2f(8.0, 7.0),
            vec2f(7.0, 6.0) * 4096.0,
        );
    return solve_mat2x2f(m, vec2f(33.0, 29.0));
}

// The larger solvers may lose about two digits. Rounding every entry of these
// systems could change a component of the solution by 1.6e-7 (3x3) or 2.8e-7
// (4x4) of its size, so the tolerances are 100 times that.

@expects(true)
fn test_solve_mixed_unknown_units_mat3x3f(lane: u32) -> bool {
    let units = vec4f(4096.0, 0.000244140625, 1.0, 1.0);
    let rows = array(
            vec4f(0.0, 1.0, 8.0, -27.0) * units,
            vec4f(1.0, 5.0, -1.0, -17.0) * units,
            vec4f(7.0, 1.0, -7.0, -17.0) * units,
        );
    let x = solve_reordered_mat3x3f(rows, lane);
    return approx_eq_rel_vec3f(x, vec3f(-0.001220703125, -12288.0, -3.0), 1.6e-5);
}

@expects(true)
fn test_solve_mixed_unknown_units_mat4x4f(lane: u32) -> bool {
    let units = vec4f(4096.0, 0.000244140625, 64.0, 1.0);
    let rows = array(
            vec4f(5.0, 8.0, 6.0, -9.0) * units,
            vec4f(7.0, 0.0, -1.0, -1.0) * units,
            vec4f(-5.0, 9.0, -7.0, -6.0) * units,
            vec4f(-2.0, -2.0, 2.0, -3.0) * units,
        );
    let x = solve_reordered_mat4x4f(rows, vec4f(46.0, 13.0, 70.0, -7.0), lane);
    return approx_eq_rel_vec4f(x, vec4f(0.000244140625, 16384.0, -0.046875, -3.0), 2.8e-5);
}

// `m * x` must match `b` to within a few roundings of the terms in each
// equation. Each lane solves a different random system. In the 3x3 and 4x4
// systems the last row is nearly the difference of the first two, which makes
// the matrix nearly singular: `x` can be far off, but the match must still hold.

// Returns four random values from -1 to 1.
fn random_row(lane: u32, row: u32) -> vec4f {
    return hash_to_signed_unit_vec4f(pcg4d(vec4u(lane, row, 17u, 0u)));
}

@expects(true)
fn test_solve_residual_mat2x2f(lane: u32) -> bool {
    // A large diagonal keeps the matrix far from singular.
    let r = random_row(lane, 0u);
    let m = mat2x2f(
            vec2f(r.x + 3.0, r.y),
            vec2f(r.z, r.w - 3.0),
        );
    let b = random_row(lane, 1u).xy;
    let x = solve_mat2x2f(m, b);
    let terms = abs(m[0] * x.x) + abs(m[1] * x.y) + abs(b);
    return all(abs(m * x - b) <= 1e-6 * terms);
}

@expects(true)
fn test_solve_residual_mat3x3f(lane: u32) -> bool {
    let r0 = random_row(lane, 0u).xyz;
    let r1 = random_row(lane, 1u).xyz;
    let r2 = r0 - r1 + random_row(lane, 2u).xyz * 0.000244140625;
    let m = transpose(
            mat3x3f(
                r0,
                r1,
                r2,
            ),
        );
    let b = random_row(lane, 3u).xyz;
    let x = solve_mat3x3f(m, b);
    let terms = abs(m[0] * x.x) + abs(m[1] * x.y) + abs(m[2] * x.z) + abs(b);
    return all(abs(m * x - b) <= 4e-6 * terms);
}

@expects(true)
fn test_solve_residual_mat4x4f(lane: u32) -> bool {
    let r0 = random_row(lane, 0u);
    let r1 = random_row(lane, 1u);
    let r2 = random_row(lane, 2u);
    let r3 = r0 - r1 + random_row(lane, 3u) * 0.000244140625;
    let m = transpose(
            mat4x4f(
                r0,
                r1,
                r2,
                r3,
            ),
        );
    let b = random_row(lane, 4u);
    let x = solve_mat4x4f(m, b);
    let terms = abs(m[0] * x.x) + abs(m[1] * x.y) + abs(m[2] * x.z) + abs(m[3] * x.w) + abs(b);
    return all(abs(m * x - b) <= 4e-6 * terms);
}

// Matrices that stretch one direction far more than the others. Unless a test
// says otherwise, the tolerance is 1e-7 times the ratio times the length of x.

// Integer matrices close to singular: each determinant is 1 or -1, though its
// terms run to thousands or more. The solutions are exact integers. The 2x2
// determinants are exact in `f32`, so that result is too. The ratios are about
// 4e5, 9.7e5 and 1.6e5.

@expects(vec2f(1.0, -2.0))
fn test_solve_nearly_singular_mat2x2f() -> vec2f {
    let m = transpose(
            mat2x2f(
                vec2f(1.0, -57.0),
                vec2f(11.0, -628.0),
            ),
        );
    return solve_mat2x2f(m, vec2f(115.0, 1267.0));
}

@expects(true)
fn test_solve_nearly_singular_mat3x3f(lane: u32) -> bool {
    let rows = array(
            vec4f(-35.0, -8.0, -56.0, -187.0),
            vec4f(4.0, -67.0, 22.0, 204.0),
            vec4f(25.0, -77.0, 59.0, 356.0),
        );
    return approx_eq_abs_vec3f(solve_reordered_mat3x3f(rows, lane), vec3f(1.0, -2.0, 3.0), 0.36);
}

@expects(true)
fn test_solve_nearly_singular_mat4x4f(lane: u32) -> bool {
    let rows = array(
            vec4f(4.0, 20.0, 33.0, 4.0),
            vec4f(1.0, 4.0, 4.0, 3.0),
            vec4f(3.0, 16.0, 26.0, 14.0),
            vec4f(-4.0, -15.0, -12.0, -13.0),
        );
    let x = solve_reordered_mat4x4f(rows, vec4f(79.0, 17.0, 105.0, -62.0), lane);
    return approx_eq_abs_vec4f(x, vec4f(1.0, -2.0, 3.0, 4.0), 0.089);
}

// The ratio is 2^20 + 1. The right side is perpendicular to the stretched
// direction (1, 1), so the solution equals it.
@expects(true)
fn test_solve_largest_ratio_mat2x2f() -> bool {
    let m = mat2x2f(
            vec2f(524289.0, 524288.0),
            vec2f(524288.0, 524289.0),
        );
    return approx_eq_abs_vec2f(solve_mat2x2f(m, vec2f(1.0, -1.0)), vec2f(1.0, -1.0), 0.15);
}

// The matrix I + 9216 n nᵀ, for unit n = (1, 2, 2) / 3, with its rows reversed.
// The ratio is 9217. For the right side (1, 1, 0) before reversal, the solution
// is (1, 1, 0) - (9216 / 9217) n. A cofactor inverse in `f32` misses by about 10%.
@expects(true)
fn test_solve_stiff_direction_mat3x3f() -> bool {
    let m = transpose(
            mat3x3f(
                vec3f(2048.0, 4096.0, 4097.0),
                vec3f(2048.0, 4097.0, 4096.0),
                vec3f(1025.0, 2048.0, 2048.0),
            ),
        );
    let x = solve_mat3x3f(m, vec3f(0.0, 1.0, 1.0));
    return approx_eq_abs_vec3f(x, vec3f(0.6667028, 0.3334057, -0.6665943), 1e-3);
}

// 65536 in every entry plus the identity, with its rows reversed. The ratio is
// 2^18 + 1. The right side is perpendicular to (1, 1, 1, 1), so before reversal
// the solution equals it.
@expects(true)
fn test_solve_stiff_direction_mat4x4f() -> bool {
    let m = transpose(
            mat4x4f(
                vec4f(65536.0, 65536.0, 65536.0, 65537.0),
                vec4f(65536.0, 65536.0, 65537.0, 65536.0),
                vec4f(65536.0, 65537.0, 65536.0, 65536.0),
                vec4f(65537.0, 65536.0, 65536.0, 65536.0),
            ),
        );
    let x = solve_mat4x4f(m, vec4f(-1.0, -3.0, 2.0, 2.0));
    return approx_eq_abs_vec4f(x, vec4f(2.0, 2.0, -3.0, -1.0), 0.11);
}

// Scaling the matrix by 2^-24 and the right side by 2^24 multiplies the
// solution (1, -2, 3, 4) by 2^48.
@expects(vec4f(281474976710656.0, -562949953421312.0, 844424930131968.0, 1125899906842624.0))
fn test_solve_magnitudes_mat4x4f() -> vec4f {
    let small = 5.9604644775390625e-8;
    let large = 16777216.0;
    let m = transpose(
            mat4x4f(
                vec4f(8.0, 4.0, 0.0, -8.0),
                vec4f(4.0, 6.0, 4.0, -6.0),
                vec4f(-2.0, 1.0, 4.0, 2.0),
                vec4f(2.0, 0.0, 0.0, 3.0),
            ),
        );
    return solve_mat4x4f(m * small, vec4f(-32.0, -20.0, 16.0, 14.0) * large);
}
