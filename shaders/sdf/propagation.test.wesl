// Generated from src/shaders/sdf/propagation.test.wesl.j2. Do not edit.
// For a line or plane, moving one cell along an axis changes the signed
// distance by `spacing` times that component of the unit normal. This gives
// neighbour distances for a known distance at the centre. Normalizing
// (3, 4) by 5 and (2, 3, 6) by 7 keeps the examples easy to check.
//
// For other cases, solve `sum(max(d - a, 0)^2) = spacing^2` by hand.
// Each axis contributes one term using its smaller neighbour distance `a`.
//
// The largest distance checked with `is_near` is 20. Adjacent `f32` values
// there differ by about 1.9e-6, so 4e-6 allows two steps there and more
// at smaller magnitudes.
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_rel_f32};
import nibe_gpu::sdf::propagation::{distance_from_neighbours_2d, distance_from_neighbours_3d};

const tolerance = 0.000004;

fn is_near(actual: f32, expected: f32) -> bool {
    return approx_eq_abs_f32(actual, expected, tolerance);
}

@expects(vec3<bool>(true))
fn test_distance_from_neighbours_line_2d() -> vec3<bool> {
    return vec3(
            // Centre distance 5 with unit normal (0.6, 0.8) and spacing 2.
            is_near(distance_from_neighbours_2d(3.8, 6.2, 3.4, 6.6, 2.0), 5.0),
            // Centre distance 3 with unit normal (0.28, 0.96) and spacing 0.5.
            is_near(distance_from_neighbours_2d(2.86, 3.14, 2.52, 3.48, 0.5), 3.0),
            // Centre distance -5 with unit normal (0.6, 0.8) and spacing 2.
            is_near(distance_from_neighbours_2d(-6.2, -3.8, -6.6, -3.4, 2.0), -5.0),
        );
}

@expects(vec3<bool>(true))
fn test_distance_from_neighbours_plane_3d() -> vec3<bool> {
    return vec3(
            // Centre distance 10 with unit normal (1/3, 2/3, 2/3) and spacing 3.
            is_near(distance_from_neighbours_3d(9.0, 11.0, 8.0, 12.0, 8.0, 12.0, 3.0), 10.0),
            // Centre distance 2 with unit normal (2/7, 3/7, 6/7) and spacing 0.875.
            is_near(distance_from_neighbours_3d(1.75, 2.25, 1.625, 2.375, 1.25, 2.75, 0.875), 2.0),
            // Centre distance -1 with unit normal (2/7, 3/7, 6/7) and spacing 7.
            is_near(distance_from_neighbours_3d(-3.0, 1.0, -4.0, 2.0, -7.0, 5.0, 7.0), -1.0),
        );
}

// Each line or plane is 1000 units from the cell centre. Near 1000, one
// step between adjacent `f32` values is about 6.1e-5. Rounding the neighbour
// distances and the final sum can each shift the result by one step. The
// absolute tolerance of 2e-4 allows three steps.
//
// Squaring the sum of the smaller distances on each axis rounds the result
// to quarters in 2D and whole numbers in 3D. Subtracting similarly large
// squared terms can then give an error greater than 0.004.
@expects(vec4<bool>(true))
fn test_distance_from_neighbours_far() -> vec4<bool> {
    return vec4(
            // The two lines have unit normals (0.6, 0.8) and (0.28, 0.96).
            approx_eq_abs_f32(
                distance_from_neighbours_2d(999.4, 1000.6, 999.2, 1000.8, 1.0),
                1000.0,
                0.0002,
            ),
            approx_eq_abs_f32(
                distance_from_neighbours_2d(999.72, 1000.28, 999.04, 1000.96, 1.0),
                1000.0,
                0.0002,
            ),
            // The two planes have unit normals (1/3, 2/3, 2/3) and (2/7, 3/7, 6/7).
            approx_eq_abs_f32(
                distance_from_neighbours_3d(
                    999.6666667,
                    1000.3333333,
                    999.3333333,
                    1000.6666667,
                    999.3333333,
                    1000.6666667,
                    1.0,
                ),
                1000.0,
                0.0002,
            ),
            approx_eq_abs_f32(
                distance_from_neighbours_3d(
                    999.7142857,
                    1000.2857143,
                    999.5714286,
                    1000.4285714,
                    999.1428571,
                    1000.8571429,
                    1.0,
                ),
                1000.0,
                0.0002,
            ),
        );
}

// The line x = 0.25 lies between the origin and the neighbour at x = 1.
// The unsigned distances 1.25, 0.75, 0.25 and 0.25 hide which side each
// neighbour is on. The estimate is 0.5 + sqrt(1.75) / 2, so the cell at
// the origin needs its true distance of 0.25 set explicitly.
@expects(true)
fn test_distance_from_neighbours_line_between_cells_2d() -> bool {
    return is_near(distance_from_neighbours_2d(1.25, 0.75, 0.25, 0.25, 1.0), 1.1614378);
}

// Swapping opposite neighbours or exchanging the x and y axes should
// leave the distance at 5.

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_x_nearest_2d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_2d(3.4, 6.6, 3.8, 6.2, 2.0), 5.0),
            is_near(distance_from_neighbours_2d(6.6, 3.4, 3.8, 6.2, 2.0), 5.0),
            is_near(distance_from_neighbours_2d(3.4, 6.6, 6.2, 3.8, 2.0), 5.0),
            is_near(distance_from_neighbours_2d(6.6, 3.4, 6.2, 3.8, 2.0), 5.0),
        );
}

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_y_nearest_2d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_2d(3.8, 6.2, 3.4, 6.6, 2.0), 5.0),
            is_near(distance_from_neighbours_2d(6.2, 3.8, 3.4, 6.6, 2.0), 5.0),
            is_near(distance_from_neighbours_2d(3.8, 6.2, 6.6, 3.4, 2.0), 5.0),
            is_near(distance_from_neighbours_2d(6.2, 3.8, 6.6, 3.4, 2.0), 5.0),
        );
}

// With spacing 7, the distance stays 20 for every permutation of the
// normal components (2/7, 3/7, 6/7) and each single reversal of an axis.

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_012_3d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_3d(18.0, 22.0, 17.0, 23.0, 14.0, 26.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(22.0, 18.0, 17.0, 23.0, 14.0, 26.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(18.0, 22.0, 23.0, 17.0, 14.0, 26.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(18.0, 22.0, 17.0, 23.0, 26.0, 14.0, 7.0), 20.0),
        );
}

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_021_3d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_3d(18.0, 22.0, 14.0, 26.0, 17.0, 23.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(22.0, 18.0, 14.0, 26.0, 17.0, 23.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(18.0, 22.0, 26.0, 14.0, 17.0, 23.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(18.0, 22.0, 14.0, 26.0, 23.0, 17.0, 7.0), 20.0),
        );
}

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_102_3d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_3d(17.0, 23.0, 18.0, 22.0, 14.0, 26.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(23.0, 17.0, 18.0, 22.0, 14.0, 26.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(17.0, 23.0, 22.0, 18.0, 14.0, 26.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(17.0, 23.0, 18.0, 22.0, 26.0, 14.0, 7.0), 20.0),
        );
}

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_120_3d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_3d(17.0, 23.0, 14.0, 26.0, 18.0, 22.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(23.0, 17.0, 14.0, 26.0, 18.0, 22.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(17.0, 23.0, 26.0, 14.0, 18.0, 22.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(17.0, 23.0, 14.0, 26.0, 22.0, 18.0, 7.0), 20.0),
        );
}

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_201_3d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_3d(14.0, 26.0, 18.0, 22.0, 17.0, 23.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(26.0, 14.0, 18.0, 22.0, 17.0, 23.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(14.0, 26.0, 22.0, 18.0, 17.0, 23.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(14.0, 26.0, 18.0, 22.0, 23.0, 17.0, 7.0), 20.0),
        );
}

@expects(vec4<bool>(true))
fn test_distance_from_neighbours_sides_210_3d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_3d(14.0, 26.0, 17.0, 23.0, 18.0, 22.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(26.0, 14.0, 17.0, 23.0, 18.0, 22.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(14.0, 26.0, 23.0, 17.0, 18.0, 22.0, 7.0), 20.0),
            is_near(distance_from_neighbours_3d(14.0, 26.0, 17.0, 23.0, 22.0, 18.0, 7.0), 20.0),
        );
}

// Even with exact neighbour distances to the origin, the estimate slightly
// exceeds the true distance of 5 at (3, 4) and 7 at (2, 3, 6).
@expects(vec2<bool>(true))
fn test_distance_from_neighbours_point() -> vec2<bool> {
    return vec2(
            // The neighbour distances are the square roots of 20, 32, 18 and 34.
            is_near(
                distance_from_neighbours_2d(4.4721360, 5.6568542, 4.2426407, 5.8309519, 1.0),
                5.0551225,
            ),
            // In 3D, take the square roots of 46, 54, 44, 56, 38 and 62.
            is_near(
                distance_from_neighbours_3d(
                    6.7823300,
                    7.3484692,
                    6.6332496,
                    7.4833148,
                    6.1644140,
                    7.8740079,
                    1.0,
                ),
                7.0404898,
            ),
        );
}

// The two axis minima differ by 0, 1.2, 2 or 3. Once the gap reaches
// the spacing of 2, only the smaller minimum affects the estimate.
@expects(vec4<bool>(true))
fn test_distance_from_neighbours_gap_2d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_2d(1.0, 9.0, 1.0, 9.0, 2.0), 2.4142136),
            is_near(distance_from_neighbours_2d(1.0, 9.0, 2.2, 9.0, 2.0), 2.8806248),
            is_near(distance_from_neighbours_2d(1.0, 9.0, 3.0, 9.0, 2.0), 3.0),
            is_near(distance_from_neighbours_2d(1.0, 9.0, 4.0, 9.0, 2.0), 3.0),
        );
}

// Two axes with minimum distance zero give 0.7071068. A third minimum
// of 0.5 lowers the estimate, while 0.75 leaves it unchanged.
// In the last case only the x axis contributes.
@expects(vec4<bool>(true))
fn test_distance_from_neighbours_gap_3d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_3d(0.0, 9.0, 0.0, 9.0, 0.0, 9.0, 1.0), 0.5773503),
            is_near(distance_from_neighbours_3d(0.0, 9.0, 0.0, 9.0, 0.5, 9.0, 1.0), 0.6937129),
            is_near(distance_from_neighbours_3d(0.0, 9.0, 0.0, 9.0, 0.75, 9.0, 1.0), 0.7071068),
            is_near(distance_from_neighbours_3d(0.0, 9.0, 1.5, 9.0, 1.25, 9.0, 1.0), 1.0),
        );
}

// Any single known neighbour gives its distance plus one cell width.
// In both 2D and 3D, expect 3.0 + 0.5 = 3.5 in every direction. Allow
// 4e-6 for differences in how GPUs round square roots and divisions.
@expects(vec4<bool>(true))
fn test_distance_from_neighbours_one_reached_2d() -> vec4<bool> {
    return vec4(
            is_near(distance_from_neighbours_2d(3.0, 1e18, 1e18, 1e18, 0.5), 3.5),
            is_near(distance_from_neighbours_2d(1e18, 3.0, 1e18, 1e18, 0.5), 3.5),
            is_near(distance_from_neighbours_2d(1e18, 1e18, 3.0, 1e18, 0.5), 3.5),
            is_near(distance_from_neighbours_2d(1e18, 1e18, 1e18, 3.0, 0.5), 3.5),
        );
}

@expects(vec3<bool>(true))
fn test_distance_from_neighbours_one_reached_minus_3d() -> vec3<bool> {
    return vec3(
            is_near(distance_from_neighbours_3d(3.0, 1e18, 1e18, 1e18, 1e18, 1e18, 0.5), 3.5),
            is_near(distance_from_neighbours_3d(1e18, 1e18, 3.0, 1e18, 1e18, 1e18, 0.5), 3.5),
            is_near(distance_from_neighbours_3d(1e18, 1e18, 1e18, 1e18, 3.0, 1e18, 0.5), 3.5),
        );
}

@expects(vec3<bool>(true))
fn test_distance_from_neighbours_one_reached_plus_3d() -> vec3<bool> {
    return vec3(
            is_near(distance_from_neighbours_3d(1e18, 3.0, 1e18, 1e18, 1e18, 1e18, 0.5), 3.5),
            is_near(distance_from_neighbours_3d(1e18, 1e18, 1e18, 3.0, 1e18, 1e18, 0.5), 3.5),
            is_near(distance_from_neighbours_3d(1e18, 1e18, 1e18, 1e18, 1e18, 3.0, 0.5), 3.5),
        );
}

// With both neighbours missing on any one axis, the other two should
// reproduce the 2D line distance of 5.
@expects(vec3<bool>(true))
fn test_distance_from_neighbours_two_axes_reached_3d() -> vec3<bool> {
    return vec3(
            is_near(distance_from_neighbours_3d(1e18, 1e18, 3.8, 6.2, 3.4, 6.6, 2.0), 5.0),
            is_near(distance_from_neighbours_3d(3.8, 6.2, 1e18, 1e18, 3.4, 6.6, 2.0), 5.0),
            is_near(distance_from_neighbours_3d(3.8, 6.2, 3.4, 6.6, 1e18, 1e18, 2.0), 5.0),
        );
}

// With no known neighbours, the estimate should stay finite and at least
// as large as the value marking unreached cells.
@expects(vec2<bool>(true))
fn test_distance_from_neighbours_none_reached() -> vec2<bool> {
    let flat = distance_from_neighbours_2d(1e18, 1e18, 1e18, 1e18, 0.5);
    let solid = distance_from_neighbours_3d(1e18, 1e18, 1e18, 1e18, 1e18, 1e18, 0.5);
    return vec2((flat >= 1e18) && (flat < 1.001e18), (solid >= 1e18) && (solid < 1.001e18));
}

// At both spacing limits (2^-60 and 2^60), zero neighbour distances give
// `spacing / sqrt(2)` in 2D and `spacing / sqrt(3)` in 3D. A relative
// tolerance of 1e-6 is about eight times the gap from 1 to the next larger
// `f32`. At these magnitudes it allows 11 steps in 2D and 9 in 3D.
@expects(vec4<bool>(true))
fn test_distance_from_neighbours_extreme_spacing() -> vec4<bool> {
    let small = 8.673617379884035e-19;
    let large = 1152921504606846976.0;
    return vec4(
            approx_eq_rel_f32(
                distance_from_neighbours_2d(0.0, 0.0, 0.0, 0.0, small),
                6.1331737e-19,
                0.000001,
            ),
            approx_eq_rel_f32(
                distance_from_neighbours_2d(0.0, 0.0, 0.0, 0.0, large),
                8.1523862e17,
                0.000001,
            ),
            approx_eq_rel_f32(
                distance_from_neighbours_3d(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, small),
                5.0077153e-19,
                0.000001,
            ),
            approx_eq_rel_f32(
                distance_from_neighbours_3d(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, large),
                6.6563954e17,
                0.000001,
            ),
        );
}
