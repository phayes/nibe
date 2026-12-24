// Generated from src/shaders/rand/sample.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::{
    encode_ordered_f32,
    encode_ordered_vec2f,
    encode_ordered_vec3f
};
import nibe_gpu::hash::float::{hash_to_unit_f32, hash_to_unit_vec2f};
import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::math::integer::wide::U64;
import nibe_gpu::rand::pcg::{pcg32_from_seed, pcg32_next_f32};
import nibe_gpu::rand::sample::{
    categorical_conditional_vec2f,
    categorical_conditional_vec3f,
    categorical_conditional_vec4f,
    categorical_vec2f,
    categorical_vec3f,
    categorical_vec4f,
    cone_direction,
    cone_direction_pdf,
    cosine_hemisphere_direction,
    cosine_hemisphere_direction_pdf,
    disk_point,
    hemisphere_direction,
    hemisphere_direction_pdf,
    sphere_direction,
    stratified,
    triangle_point_2d,
    triangle_point_3d,
    triangle_weights
};
import nibe_gpu::transforms::frame::orthonormal_basis;

// Returns whether the bits of `value` are between `lowest` and `highest`,
// including both bounds. The bounds must represent values with the same sign.
// Order them by bit pattern.
fn bits_within(value: f32, lowest: u32, highest: u32) -> bool {
    let bits = bitcast<u32>(value);
    return bits >= lowest && bits <= highest;
}
// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec2f(value: vec2f, low: vec2f, high: vec2f) -> bool {
    let key = encode_ordered_vec2f(value);
    return all(key >= encode_ordered_vec2f(low)) && all(key <= encode_ordered_vec2f(high));
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}

// Results are checked exactly where the arithmetic is exact. Otherwise they are
// checked against bounds computed independently in Python double precision,
// widened by the error WGSL allows: 0.001 for results that use `cos` and `sin`
// (2^-11 absolute each), and 3 ULP for one division (2.5 ULP).

// The largest `f32` below one, 1 - 2^-24. Inputs and expected values that must
// be one particular `f32` are written out in full, since WGSL may round any
// other decimal literal to either neighbouring `f32`.
const below_one: f32 = 0.999999940395355224609375;

// Returns whether every component of `value` is within 0.001 of `reference`.
// Callers pass the reference as a literal; the bounds are formed from it here.
fn near_vec2f(value: vec2f, reference: vec2f) -> bool {
    return within_vec2f(value, reference - 0.001, reference + 0.001);
}

fn near_vec3f(value: vec3f, reference: vec3f) -> bool {
    return within_vec3f(value, reference - 0.001, reference + 0.001);
}

// Side of the square grid of inputs used by the distribution tests. Input `i`
// along an axis is the cell midpoint `(i + 0.5) / 16`, computed exactly.
const grid = 16u;

fn grid_input(i: u32, j: u32) -> vec2f {
    return (vec2f(f32(i), f32(j)) + 0.5) * 0.0625;
}

// Tests for `triangle_weights`: Heitz's low-distortion map. Expected weights are
// worked by hand from the map: halve the smaller input, subtract it from the
// larger, and give `1 - larger` to `wc`. All are exact binary fractions.

// `u.x < u.y`: `wa = 0.25 / 2 = 0.125`, `wb = 0.75 - 0.125 = 0.625`.
@expects(vec3f(0.125, 0.625, 0.25))
fn test_triangle_weights_x_below_y() -> vec3f {
    return triangle_weights(vec2f(0.25, 0.75));
}

// `u.x >= u.y`: `wb = 0.25 / 2 = 0.125`, `wa = 0.75 - 0.125 = 0.625`.
@expects(vec3f(0.625, 0.125, 0.25))
fn test_triangle_weights_x_above_y() -> vec3f {
    return triangle_weights(vec2f(0.75, 0.25));
}

// On the diagonal both branches give `wa = wb = u / 2`: (0.25, 0.25, 0.5).
@expects(vec3f(0.25, 0.25, 0.5))
fn test_triangle_weights_diagonal() -> vec3f {
    return triangle_weights(vec2f(0.5));
}

// The input square's corners map to `c`, `a`, `b` and the midpoint of `ab`.
@expects(vec4<bool>(true))
fn test_triangle_weights_square_corners() -> vec4<bool> {
    return vec4(
            all(triangle_weights(vec2f(0.0, 0.0)) == vec3f(0.0, 0.0, 1.0)),
            all(triangle_weights(vec2f(1.0, 0.0)) == vec3f(1.0, 0.0, 0.0)),
            all(triangle_weights(vec2f(0.0, 1.0)) == vec3f(0.0, 1.0, 0.0)),
            all(triangle_weights(vec2f(1.0, 1.0)) == vec3f(0.5, 0.5, 0.0)),
        );
}

// Inputs just below one stay in [0, 1]: `(0.99999994, 0)` is next to `a` and
// `(0.99999994, 0.99999994)` next to the midpoint of `ab`, with `wc = 2^-24`.
@expects(vec2<bool>(true))
fn test_triangle_weights_near_one() -> vec2<bool> {
    return vec2(
            all(
                triangle_weights(vec2f(below_one, 0.0))
                == vec3f(below_one, 0.0, 5.9604644775390625e-8),
            ),
            all(
                triangle_weights(vec2f(below_one)) == vec3f(
                    0.4999999701976776123046875,
                    0.4999999701976776123046875,
                    5.9604644775390625e-8,
                ),
            ),
        );
}

// Over the 16 x 16 grid every weight is in [0, 1] and the three sum to exactly
// one: the grid inputs are multiples of 1/32, so every step is exact.
@expects(vec2<bool>(true))
fn test_triangle_weights_grid_in_range() -> vec2<bool> {
    var sums_ok = true;
    var in_range = true;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let w = triangle_weights(grid_input(i, j));
            sums_ok = sums_ok && w.x + w.y + w.z == 1.0;
            in_range = in_range && all(w >= vec3f(0.0)) && all(w <= vec3f(1.0));
        }
    }
    return vec2(sums_ok, in_range);
}

// The mean weights over the grid are exactly 0.3330078125 for `wa` and `wb` and
// 0.333984375 for `wc`, near the centroid's 1/3. Every sum is a multiple of 2^-6
// below 256, and dividing by 256 is a power-of-two scaling, so the means are
// exact. The square-root barycentric map would give about 0.33246 for `wa`.
@expects(vec3f(0.3330078125, 0.3330078125, 0.333984375))
fn test_triangle_weights_grid_mean() -> vec3f {
    var total = vec3f(0.0);
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            total += triangle_weights(grid_input(i, j));
        }
    }
    return total * 0.00390625;
}

// Tests for `triangle_point`. Corners, weights and products are exact binary
// fractions, so the points are exact.

// With `u = (0.25, 0.75)` the weights are (0.125, 0.625, 0.25), so the point is
// `0.125 * a + 0.625 * b + 0.25 * c` = (3, 3). With `u = (1, 0)` it is corner `a`.
@expects(vec4f(3.0, 3.0, -2.0, 1.0))
fn test_triangle_point_2d() -> vec4f {
    let a = vec2f(-2.0, 1.0);
    let b = vec2f(6.0, 1.0);
    let c = vec2f(-2.0, 9.0);
    return vec4f(
            triangle_point_2d(vec2f(0.25, 0.75), a, b, c),
            triangle_point_2d(vec2f(1.0, 0.0), a, b, c),
        );
}

// With `u = (0.75, 0.25)` the weights are (0.625, 0.125, 0.25), giving
// (0.625, 0.5, -2). `u = (1, 1)` lands at the midpoint of edge `ab`, (0.5, 2, 0).
@expects(vec2<bool>(true))
fn test_triangle_point_3d() -> vec2<bool> {
    let a = vec3f(1.0, 0.0, 0.0);
    let b = vec3f(0.0, 4.0, 0.0);
    let c = vec3f(0.0, 0.0, -8.0);
    let inner = triangle_point_3d(vec2f(0.75, 0.25), a, b, c);
    let edge = triangle_point_3d(vec2f(1.0), a, b, c);
    return vec2(all(inner == vec3f(0.625, 0.5, -2.0)), all(edge == vec3f(0.5, 2.0, 0.0)));
}

// Tests for `disk_point`: Shirley and Chiu's concentric map.

// The centre maps to the origin exactly; it has no angle to compute.
@expects(vec2f(0.0, 0.0))
fn test_disk_point_centre() -> vec2f {
    return disk_point(vec2f(0.5));
}

// Edge midpoints of the input square map to the matching points on the circle,
// and the corner `(0, 0)` maps to the diagonal (-0.707107, -0.707107).
@expects(vec4<bool>(true))
fn test_disk_point_square_edges_and_corner() -> vec4<bool> {
    return vec4(
            near_vec2f(disk_point(vec2f(1.0, 0.5)), vec2f(1.0, 0.0)),
            near_vec2f(disk_point(vec2f(0.5, 1.0)), vec2f(0.0, 1.0)),
            near_vec2f(disk_point(vec2f(0.5, 0.0)), vec2f(0.0, -1.0)),
            near_vec2f(disk_point(vec2f(0.0)), vec2f(-0.707107, -0.707107)),
        );
}

// `u = (0.75, 0.6)` lies on the square ring of half-width 0.5, so its radius is
// 0.5. Its angle is pi/4 * 0.4, giving (0.475528, 0.154508). `u = (0.1, 0.8)`
// gives (-0.665176, 0.444456) from the other branch.
@expects(vec2<bool>(true))
fn test_disk_point_interior() -> vec2<bool> {
    return vec2(
            near_vec2f(disk_point(vec2f(0.75, 0.6)), vec2f(0.475528, 0.154508)),
            near_vec2f(disk_point(vec2f(0.1, 0.8)), vec2f(-0.665176, 0.444456)),
        );
}

// An area-uniform map puts a fraction r^2 of the points inside radius r. On the
// 16 x 16 grid, the radii are the odd multiples of 1/16, so exactly 64 points
// (1/4) fall inside radius 0.5 and 144 (9/16) inside 0.75, each at least 0.06
// from those boundaries. Every point stays within 1.001 of the origin.
@expects(vec3<bool>(true))
fn test_disk_point_grid_is_area_uniform() -> vec3<bool> {
    var inside_half = 0u;
    var inside_three_quarters = 0u;
    var in_disk = true;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let radius = length(disk_point(grid_input(i, j)));
            inside_half += select(0u, 1u, within(radius, 0.0, 0.5));
            inside_three_quarters += select(0u, 1u, within(radius, 0.0, 0.75));
            in_disk = in_disk && within(radius, 0.0, 1.001);
        }
    }
    return vec3(inside_half == 64u, inside_three_quarters == 144u, in_disk);
}

// Tests for `sphere_direction`. The height `z = 1 - 2 * u.x` is exact for these
// inputs, so it is checked exactly; `x` and `y` use `cos` and `sin`.

// `u.x = 0` is the `+z` pole, `u.x = 0.5` the equator, and `u.x = 0.25` the
// height `0.5`, whose ring radius is sqrt(3)/2. `u.y = 0.5` is the `+x` side, and
// `u.y = 0.75` a quarter turn on, the `+y` side.
@expects(vec4<bool>(true))
fn test_sphere_direction_literals() -> vec4<bool> {
    let pole = sphere_direction(vec2f(0.0, 0.5));
    let east = sphere_direction(vec2f(0.5, 0.5));
    let north = sphere_direction(vec2f(0.5, 0.75));
    let high = sphere_direction(vec2f(0.25, 0.5));
    return vec4(
            near_vec2f(pole.xy, vec2f(0.0, 0.0)) && pole.z == 1.0,
            near_vec2f(east.xy, vec2f(1.0, 0.0)) && east.z == 0.0,
            near_vec2f(north.xy, vec2f(0.0, 1.0)) && north.z == 0.0,
            near_vec2f(high.xy, vec2f(0.866025, 0.0)) && high.z == 0.5,
        );
}

// Inputs just below one reach the `-z` pole: `z = 1 - 2 * 0.99999994` is exactly
// -0.99999988, and the ring radius is about 0.00049.
@expects(true)
fn test_sphere_direction_near_one() -> bool {
    let d = sphere_direction(vec2f(below_one));
    return near_vec2f(d.xy, vec2f(0.0, 0.0)) && d.z == -0.99999988079071044921875;
}

// Over the 16 x 16 grid every direction has unit length, and the cap above
// `z = 0.5`, a quarter of the sphere's area, holds exactly 64 points. An even
// spread of the polar angle instead would put only 1/6 there.
@expects(vec2<bool>(true))
fn test_sphere_direction_grid_is_uniform() -> vec2<bool> {
    var unit = true;
    var in_cap = 0u;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = sphere_direction(grid_input(i, j));
            unit = unit && within(length(d), 0.999, 1.001);
            in_cap += select(0u, 1u, within(d.z, 0.5, 1.0));
        }
    }
    return vec2(unit, in_cap == 64u);
}

// The grid mean of each squared component is near 1/3. For `z`, exact
// arithmetic gives exactly 0.33203125. For `x` and `y`, the references are
// 0.333984, widened by 0.001 for `cos` and `sin`.
@expects(vec2<bool>(true))
fn test_sphere_direction_grid_mean_squares() -> vec2<bool> {
    var squares = vec3f(0.0);
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = sphere_direction(grid_input(i, j));
            squares += d * d;
        }
    }
    let mean = squares * 0.00390625;
    return vec2(near_vec2f(mean.xy, vec2f(0.333984)), mean.z == 0.33203125);
}

// The hemisphere and cone tests use distances from the axis, grid means and
// densities computed in double precision with the `math` module in Python 3.14.8.
// The reference bit patterns come from rounding those values to `f32` with
// NumPy 2.4.4.

// Tests for `hemisphere_direction`. These inputs give exact heights
// `z = 1 - u.x`. Allow 0.001 in `x` and `y` for `cos` and `sin`.

// Check the pole at `u.x = 0` and the horizon at `u.x = 1`. Between them,
// the distance from the axis is `sqrt(1 - z^2)`. At height 0.75 this gives
// 0.661438 toward `+x` (`u.y = 0.5`). At height 0.5 it gives 0.866025
// toward `+y` (`u.y = 0.75`).
@expects(vec4<bool>(true))
fn test_hemisphere_direction_literals() -> vec4<bool> {
    let pole = hemisphere_direction(vec2f(0.0, 0.5));
    let horizon = hemisphere_direction(vec2f(1.0, 0.5));
    let high = hemisphere_direction(vec2f(0.25, 0.5));
    let north = hemisphere_direction(vec2f(0.5, 0.75));
    return vec4(
            near_vec2f(pole.xy, vec2f(0.0, 0.0)) && pole.z == 1.0,
            near_vec2f(horizon.xy, vec2f(1.0, 0.0)) && horizon.z == 0.0,
            near_vec2f(high.xy, vec2f(0.661438, 0.0)) && high.z == 0.75,
            near_vec2f(north.xy, vec2f(0.0, 0.866025)) && north.z == 0.5,
        );
}

// Both ends of the turn (`u.y = 0` and 1) point toward `-x` to within
// rounding. A quarter turn from the start (`u.y = 0.25`) points toward `-y`.
// At height 0.5 the distance from the axis is 0.866025.
@expects(vec3<bool>(true))
fn test_hemisphere_direction_angle() -> vec3<bool> {
    return vec3(
            near_vec2f(hemisphere_direction(vec2f(0.5, 0.0)).xy, vec2f(-0.866025, 0.0)),
            near_vec2f(hemisphere_direction(vec2f(0.5, 0.25)).xy, vec2f(0.0, -0.866025)),
            near_vec2f(hemisphere_direction(vec2f(0.5, 1.0)).xy, vec2f(-0.866025, 0.0)),
        );
}

// Check that the directions have unit length at two opposite corners and
// just inside the second. At (0, 0) the direction points along `+z`. At (1, 1)
// it lies on the horizon. When `u.x` is 0.99999994, the largest `f32` below 1,
// the height above the horizon is exactly 2^-24.
@expects(vec3<bool>(true))
fn test_hemisphere_direction_corners() -> vec3<bool> {
    let first = hemisphere_direction(vec2f(0.0));
    let last = hemisphere_direction(vec2f(1.0));
    let below = hemisphere_direction(vec2f(below_one));
    return vec3(
            within(length(first), 0.999, 1.001) && first.z == 1.0,
            within(length(last), 0.999, 1.001) && last.z == 0.0,
            within(length(below), 0.999, 1.001) && below.z == 5.9604644775390625e-8,
        );
}

// Equal height intervals cover equal areas on a hemisphere. Of the 16 × 16
// samples, 128 should lie above 0.5 and 64 above 0.75. Cosine weighting would
// put 192 above 0.5. Check that all heights lie in [0, 1] and all lengths
// are within 0.001 of 1.
@expects(vec4<bool>(true))
fn test_hemisphere_direction_grid_is_uniform() -> vec4<bool> {
    var unit = true;
    var above = true;
    var in_half = 0u;
    var in_quarter = 0u;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = hemisphere_direction(grid_input(i, j));
            unit = unit && within(length(d), 0.999, 1.001);
            above = above && within(d.z, 0.0, 1.0);
            in_half += select(0u, 1u, within(d.z, 0.5, 1.0));
            in_quarter += select(0u, 1u, within(d.z, 0.75, 1.0));
        }
    }
    return vec4(unit, above, in_half == 128u, in_quarter == 64u);
}

// The heights are odd multiples of 1/32, so their sum and mean (0.5) are
// exact. Symmetry splits the mean of `1 - z^2` equally between `x^2` and `y^2`.
// Each averages 0.333496 on this grid. Allow 0.001 for `cos` and `sin`.
@expects(vec2<bool>(true))
fn test_hemisphere_direction_grid_means() -> vec2<bool> {
    var squares = vec2f(0.0);
    var height = 0.0;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = hemisphere_direction(grid_input(i, j));
            squares += d.xy * d.xy;
            height += d.z;
        }
    }
    return vec2(near_vec2f(squares * 0.00390625, vec2f(0.333496)), height * 0.00390625 == 0.5);
}

// Tests for `hemisphere_direction_pdf`. A hemisphere covers 2π steradians,
// so the density is 1/(2π), about 0.15915494 (`0x3e22f983`). Allow 1 ULP
// for rounding the constant.

// Check the same density at the pole, at height 0.25 and on the horizon.
// Both a direction just below the horizon and the opposite pole give zero.
@expects(vec4<bool>(true))
fn test_hemisphere_direction_pdf() -> vec4<bool> {
    return vec4(
            bits_within(hemisphere_direction_pdf(1.0), 0x3e22f982u, 0x3e22f984u),
            bits_within(hemisphere_direction_pdf(0.25), 0x3e22f982u, 0x3e22f984u),
            bits_within(hemisphere_direction_pdf(0.0), 0x3e22f982u, 0x3e22f984u),
            hemisphere_direction_pdf(-0.000001) == 0.0 && hemisphere_direction_pdf(-1.0) == 0.0,
        );
}

// If rounding gives a dot product of 1.000001, the density should still
// match the density along the hemisphere axis.
@expects(true)
fn test_hemisphere_direction_pdf_cosine_above_one() -> bool {
    return bits_within(hemisphere_direction_pdf(1.000001), 0x3e22f982u, 0x3e22f984u);
}

// Tests for `cosine_hemisphere_direction`. Allow 0.001 in `x` and `y` for
// `cos` and `sin`. For nonzero heights `sqrt(1 - u.x)` in the examples below,
// allow 1e-6 for `sqrt` and the rounded reference values.

// The endpoints of `u.x` give the pole and the horizon. At `u.x = 0.25`,
// the distance from the axis is 0.5 and the height is 0.866025. At 0.75
// they swap. At 0.5 both are 0.707107, with `u.y = 0.25` pointing toward `-y`.
@expects(array<bool, 5>(true, true, true, true, true))
fn test_cosine_hemisphere_direction_literals() -> array<bool, 5> {
    let pole = cosine_hemisphere_direction(vec2f(0.0, 0.5));
    let horizon = cosine_hemisphere_direction(vec2f(1.0, 0.5));
    let high = cosine_hemisphere_direction(vec2f(0.25, 0.5));
    let north = cosine_hemisphere_direction(vec2f(0.75, 0.75));
    let south = cosine_hemisphere_direction(vec2f(0.5, 0.25));
    return array<bool, 5>(
            near_vec2f(pole.xy, vec2f(0.0, 0.0)) && near(pole.z, 1.0, 0.000001),
            near_vec2f(horizon.xy, vec2f(1.0, 0.0)) && horizon.z == 0.0,
            near_vec2f(high.xy, vec2f(0.5, 0.0)) && near(high.z, 0.866025, 0.000001),
            near_vec2f(north.xy, vec2f(0.0, 0.866025)) && near(north.z, 0.5, 0.000001),
            near_vec2f(south.xy, vec2f(0.0, -0.707107)) && near(south.z, 0.707107, 0.000001),
        );
}

// With cosine weighting, the fraction above height `z` is `1 - z^2`. On the
// 16 × 16 grid, expect 192 above 0.5 and 128 above 0.707107. The nearest
// heights straddle each threshold by a wide margin (0.4677 and 0.5303,
// then 0.6847 and 0.7289). Uniform sampling would give 128 and 80. Check
// each length to within 0.001 of 1.
@expects(vec3<bool>(true))
fn test_cosine_hemisphere_direction_grid_is_cosine_weighted() -> vec3<bool> {
    var unit = true;
    var above_half = 0u;
    var above_diagonal = 0u;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = cosine_hemisphere_direction(grid_input(i, j));
            unit = unit && within(length(d), 0.999, 1.001);
            above_half += select(0u, 1u, within(d.z, 0.5, 1.0));
            above_diagonal += select(0u, 1u, within(d.z, 0.707107, 1.0));
        }
    }
    return vec3(unit, above_half == 192u, above_diagonal == 128u);
}

// Cosine weighting gives a mean height of 2/3, compared with 0.5 for uniform
// sampling. On this grid, `z` averages 0.667537 and `z^2` averages 0.5. Allow
// 1e-5 for `sqrt` and rounding in the sums. By symmetry, `x^2` and `y^2` each
// average 0.25. Allow 0.001 for `cos` and `sin`.
@expects(vec3<bool>(true))
fn test_cosine_hemisphere_direction_grid_means() -> vec3<bool> {
    var squares = vec3f(0.0);
    var height = 0.0;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = cosine_hemisphere_direction(grid_input(i, j));
            squares += d * d;
            height += d.z;
        }
    }
    let mean = squares * 0.00390625;
    return vec3(
            near_vec2f(mean.xy, vec2f(0.25)),
            near(mean.z, 0.5, 0.00001),
            near(height * 0.00390625, 0.667537, 0.00001),
        );
}

// For the largest `f32` below 1, the height is `sqrt(2^-24)` = 2^-12, about
// 0.00024414. Its density is `z / pi`, about 7.77e-5. Check that the density
// stays positive here and reaches zero at `u.x = 1`.
@expects(vec3<bool>(true))
fn test_cosine_hemisphere_direction_near_horizon() -> vec3<bool> {
    let low = cosine_hemisphere_direction(vec2f(below_one, 0.5));
    let horizon = cosine_hemisphere_direction(vec2f(1.0, 0.5));
    return vec3(
            within(low.z, 0.00024, 0.000245),
            within(cosine_hemisphere_direction_pdf(low.z), 0.000076, 0.000078),
            cosine_hemisphere_direction_pdf(horizon.z) == 0.0,
        );
}

// Check for unit length at the pole, on the horizon and just above it.
// The inputs (0, 0) and (1, 1) give the pole and horizon, respectively.
// At `u.x = 0.99999994`, the largest `f32` below 1, the expected height
// is 2^-12, about 0.00024414.
@expects(vec3<bool>(true))
fn test_cosine_hemisphere_direction_corners() -> vec3<bool> {
    let first = cosine_hemisphere_direction(vec2f(0.0));
    let last = cosine_hemisphere_direction(vec2f(1.0));
    let below = cosine_hemisphere_direction(vec2f(below_one));
    return vec3(
            within(length(first), 0.999, 1.001) && near(first.z, 1.0, 0.000001),
            within(length(last), 0.999, 1.001) && last.z == 0.0,
            within(length(below), 0.999, 1.001) && within(below.z, 0.00024, 0.000245),
        );
}

// Tests for `cosine_hemisphere_direction_pdf`. Allow 2 ULP from the double
// precision reference for rounding 1/π and multiplying by the cosine.

// Halving the cosine should halve the density. Start at 1/π on the axis,
// about 0.31830987 (`0x3ea2f983`), then check 0.15915494 (`0x3e22f983`)
// and 0.07957747 (`0x3da2f983`). On and below the horizon expect zero.
@expects(vec4<bool>(true))
fn test_cosine_hemisphere_direction_pdf() -> vec4<bool> {
    return vec4(
            bits_within(cosine_hemisphere_direction_pdf(1.0), 0x3ea2f981u, 0x3ea2f985u),
            bits_within(cosine_hemisphere_direction_pdf(0.5), 0x3e22f981u, 0x3e22f985u),
            bits_within(cosine_hemisphere_direction_pdf(0.25), 0x3da2f981u, 0x3da2f985u),
            cosine_hemisphere_direction_pdf(0.0) == 0.0
            && cosine_hemisphere_direction_pdf(-0.5) == 0.0,
        );
}

// The density should keep increasing when the cosine exceeds 1. The input is
// 1 + 2^-20, about 1.00000095. Dividing by π gives about 0.31831019. The
// rounded reference (`0x3ea2f98e`) is 11 `f32` steps above the reference for
// a cosine of 1.
@expects(true)
fn test_cosine_hemisphere_direction_pdf_cosine_above_one() -> bool {
    return bits_within(
            cosine_hemisphere_direction_pdf(1.00000095367431640625),
            0x3ea2f98cu,
            0x3ea2f990u,
        );
}

// Tests for `cone_direction`. Check heights exactly when the inputs give
// exact results. Allow 0.001 in `x` and `y` for `cos` and `sin` unless the
// cone is narrow enough to use a tighter bound.

// With `cos_theta_max = 0.5`, the edge is 60° from `+z`. Check the pole at
// `u.x = 0` and the edge at `u.x = 1` (height 0.5, radius 0.866025). Halfway
// in height, `u.x = 0.5` gives `z = 0.75` and radius 0.661438. Check both
// the `+y` and `-y` sides of that circle.
@expects(vec4<bool>(true))
fn test_cone_direction_literals() -> vec4<bool> {
    let pole = cone_direction(vec2f(0.0, 0.5), 0.5);
    let edge = cone_direction(vec2f(1.0, 0.5), 0.5);
    let north = cone_direction(vec2f(0.5, 0.75), 0.5);
    let south = cone_direction(vec2f(0.5, 0.25), 0.5);
    return vec4(
            near_vec2f(pole.xy, vec2f(0.0, 0.0)) && pole.z == 1.0,
            near_vec2f(edge.xy, vec2f(0.866025, 0.0)) && edge.z == 0.5,
            near_vec2f(north.xy, vec2f(0.0, 0.661438)) && north.z == 0.75,
            near_vec2f(south.xy, vec2f(0.0, -0.661438)) && south.z == 0.75,
        );
}

// At `cos_theta_max = 0`, the cone covers a hemisphere. Check height 0.75
// and radius 0.661438 at `u.x = 0.25`, then the horizon at `u.x = 1`.
// At `cos_theta_max = -0.5`, the edge lies below the horizon at height -0.5.
// Halfway down (`u.x = 0.5`), the height is 0.25 and the radius is 0.968246.
@expects(vec4<bool>(true))
fn test_cone_direction_wide_cones() -> vec4<bool> {
    let high = cone_direction(vec2f(0.25, 0.5), 0.0);
    let horizon = cone_direction(vec2f(1.0, 0.75), 0.0);
    let low = cone_direction(vec2f(0.5, 0.5), -0.5);
    let edge = cone_direction(vec2f(1.0, 0.5), -0.5);
    return vec4(
            near_vec2f(high.xy, vec2f(0.661438, 0.0)) && high.z == 0.75,
            near_vec2f(horizon.xy, vec2f(0.0, 1.0)) && horizon.z == 0.0,
            near_vec2f(low.xy, vec2f(0.968246, 0.0)) && low.z == 0.25,
            near_vec2f(edge.xy, vec2f(0.866025, 0.0)) && edge.z == -0.5,
        );
}

// At `cos_theta_max = -1`, the cone covers the sphere. Check height 0.5 and
// radius 0.866025 at `u.x = 0.25`, the equator at 0.5 and the `-z` pole at 1.
// At `cos_theta_max = 1`, both inputs must give exactly `(0, 0, 1)`.
@expects(vec4<bool>(true))
fn test_cone_direction_sphere_and_axis() -> vec4<bool> {
    let high = cone_direction(vec2f(0.25, 0.5), -1.0);
    let equator = cone_direction(vec2f(0.5, 0.75), -1.0);
    let bottom = cone_direction(vec2f(1.0, 0.5), -1.0);
    return vec4(
            near_vec2f(high.xy, vec2f(0.866025, 0.0)) && high.z == 0.5,
            near_vec2f(equator.xy, vec2f(0.0, 1.0)) && equator.z == 0.0,
            near_vec2f(bottom.xy, vec2f(0.0, 0.0)) && bottom.z == -1.0,
            all(cone_direction(vec2f(0.3, 0.9), 1.0) == vec3f(0.0, 0.0, 1.0))
            && all(cone_direction(vec2f(1.0), 1.0) == vec3f(0.0, 0.0, 1.0)),
        );
}

// With `cos_theta_max = 0.5`, (0, 0) samples the axis and (1, 1) samples
// the edge. At `u.x = 0.99999994`, the exact height 0.5 + 2^-25 lies halfway
// between two `f32` values. Accept either 0.5 or 0.50000006 and check for
// unit length in all three cases.
@expects(vec3<bool>(true))
fn test_cone_direction_corners() -> vec3<bool> {
    let first = cone_direction(vec2f(0.0), 0.5);
    let last = cone_direction(vec2f(1.0), 0.5);
    let below = cone_direction(vec2f(below_one), 0.5);
    return vec3(
            within(length(first), 0.999, 1.001) && first.z == 1.0,
            within(length(last), 0.999, 1.001) && last.z == 0.5,
            within(length(below), 0.999, 1.001) && within(below.z, 0.5, 0.500000059604644775390625),
        );
}

// With `cos_theta_max = -1`, the cone covers the whole sphere. Check for unit
// length at both poles and just short of the `-z` pole. With both inputs set
// to the largest `f32` below 1, the expected height is `-0.99999988` as an `f32`.
// The sample lies about sqrt(2^-22), or 0.000488281, from the axis toward `-x`.
// Allow 3e-7 in `x` and `y` for the 2^-11 error in `cos` and `sin` scaled by
// that distance.
@expects(vec4<bool>(true))
fn test_cone_direction_near_opposite_pole() -> vec4<bool> {
    let first = cone_direction(vec2f(0.0), -1.0);
    let last = cone_direction(vec2f(1.0), -1.0);
    let below = cone_direction(vec2f(below_one), -1.0);
    return vec4(
            within(length(first), 0.999, 1.001) && first.z == 1.0,
            within(length(last), 0.999, 1.001) && last.z == -1.0,
            within(length(below), 0.999, 1.001) && below.z == -0.99999988079071044921875,
            near(below.x, -0.000488281, 0.0000003) && near(below.y, 0.0, 0.0000003),
        );
}

// In the narrowest nonzero cone (`cos_theta_max = 0.99999994`), the height
// drops by only 2^-24 from pole to edge. The radius is about 0.000345267
// at the edge and 0.000244141 at `u.x = 0.5`. Computing the latter from the
// rounded height (0.99999994 or 1) would give the edge radius or zero.
// Allow 2.5e-7 in `x` and `y` to cover the 2^-11 error in `cos` and `sin`
// scaled by the radius.
@expects(vec4<bool>(true))
fn test_cone_direction_narrow_cone() -> vec4<bool> {
    let edge = cone_direction(vec2f(1.0, 0.5), below_one);
    let inner = cone_direction(vec2f(0.5, 0.5), below_one);
    return vec4(
            near(edge.x, 0.000345267, 0.00000025) && near(edge.y, 0.0, 0.00000025),
            edge.z == below_one,
            near(inner.x, 0.000244141, 0.00000025) && near(inner.y, 0.0, 0.00000025),
            within(inner.z, below_one, 1.0),
        );
}

// For 0.2, 0.4 and 0.01, `1 - (1 - cos_theta_max)` rounds below the edge in
// `f32` when each step rounds to nearest. Check that `u.x = 1` still gives a
// height from `cos_theta_max` to 1e-7 above it, which covers rounding the
// other way, and that the density there exceeds 0.1.
@expects(vec3<bool>(true))
fn test_cone_direction_edge_stays_in_cone() -> vec3<bool> {
    let a = cone_direction(vec2f(1.0, 0.5), 0.2);
    let b = cone_direction(vec2f(1.0, 0.5), 0.4);
    let c = cone_direction(vec2f(1.0, 0.5), 0.01);
    return vec3(
            within(a.z, 0.2, 0.2000001) && cone_direction_pdf(a.z, 0.2) > 0.1,
            within(b.z, 0.4, 0.4000001) && cone_direction_pdf(b.z, 0.4) > 0.1,
            within(c.z, 0.01, 0.0100001) && cone_direction_pdf(c.z, 0.01) > 0.1,
        );
}

// With `cos_theta_max = 0.5`, heights span [0.5, 1]. Uniform sampling puts
// 128 of the 16 × 16 samples above the midpoint, 0.75. The heights are odd
// multiples of 1/64, so their mean is exactly 0.75. Check that every sample
// stays in the cone and its length is within 0.001 of 1.
@expects(vec4<bool>(true))
fn test_cone_direction_grid_is_uniform() -> vec4<bool> {
    var unit = true;
    var in_cone = true;
    var in_half = 0u;
    var height = 0.0;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = cone_direction(grid_input(i, j), 0.5);
            unit = unit && within(length(d), 0.999, 1.001);
            in_cone = in_cone && within(d.z, 0.5, 1.0);
            in_half += select(0u, 1u, within(d.z, 0.75, 1.0));
            height += d.z;
        }
    }
    return vec4(unit, in_cone, in_half == 128u, height * 0.00390625 == 0.75);
}

// For `cos_theta_max = 0.5`, symmetry splits the grid mean of `1 - z^2`
// equally between `x^2` and `y^2`. Each averages 0.208374. Allow 0.001 for
// `cos` and `sin`.
@expects(true)
fn test_cone_direction_grid_mean_squares() -> bool {
    var squares = vec2f(0.0);
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let d = cone_direction(grid_input(i, j), 0.5);
            squares += d.xy * d.xy;
        }
    }
    return near_vec2f(squares * 0.00390625, vec2f(0.208374));
}

// Tests for `cone_direction_pdf`. Allow 5 ULP from the double precision
// reference. This covers 2.5 ULP for division plus rounding in 1/(2π)
// and `1 - cos_theta_max`.

// At `cos_theta_max = 0.5`, the cone covers π steradians. Both the axis and
// the edge have density 1/π, about 0.31830987 (`0x3ea2f983`). Check for zero
// one `f32` step outside the edge and opposite the axis.
@expects(vec4<bool>(true))
fn test_cone_direction_pdf_edge() -> vec4<bool> {
    return vec4(
            bits_within(cone_direction_pdf(1.0, 0.5), 0x3ea2f97eu, 0x3ea2f988u),
            bits_within(cone_direction_pdf(0.5, 0.5), 0x3ea2f97eu, 0x3ea2f988u),
            cone_direction_pdf(0.4999999701976776123046875, 0.5) == 0.0,
            cone_direction_pdf(-1.0, 0.5) == 0.0,
        );
}

// The density is the reciprocal of the solid angle. Check four cone sizes.
// - Hemisphere (0) gives 1/(2π), about 0.15915494 (`0x3e22f983`).
// - Full sphere (-1) gives 1/(4π), about 0.07957747 (`0x3da2f983`), even
//   opposite the axis.
// - `cos_theta_max = -0.5` gives 1/(3π), about 0.10610329 (`0x3dd94caf`).
// - `cos_theta_max = 0.75` gives 2/π, about 0.63661975 (`0x3f22f983`).
@expects(vec4<bool>(true))
fn test_cone_direction_pdf_solid_angles() -> vec4<bool> {
    return vec4(
            bits_within(cone_direction_pdf(0.0, 0.0), 0x3e22f97eu, 0x3e22f988u),
            bits_within(cone_direction_pdf(-1.0, -1.0), 0x3da2f97eu, 0x3da2f988u),
            bits_within(cone_direction_pdf(0.25, -0.5), 0x3dd94caau, 0x3dd94cb4u),
            bits_within(cone_direction_pdf(0.8, 0.75), 0x3f22f97eu, 0x3f22f988u),
        );
}

// The narrowest nonzero cone (`cos_theta_max = 0.99999994`) covers
// 2π × 2^-24 steradians. Its density is about 2670176.9 before rounding
// to `f32` (`0x4a22f983`). Check the axis and edge, then check for zero
// one step outside at height 0.99999988.
@expects(vec3<bool>(true))
fn test_cone_direction_pdf_narrow_cone() -> vec3<bool> {
    return vec3(
            bits_within(cone_direction_pdf(1.0, below_one), 0x4a22f97eu, 0x4a22f988u),
            bits_within(cone_direction_pdf(below_one, below_one), 0x4a22f97eu, 0x4a22f988u),
            cone_direction_pdf(0.99999988079071044921875, below_one) == 0.0,
        );
}

// With `cos_theta_max = 0.5`, the density throughout the cone is 1/π
// (`0x3ea2f983`). Expect the same density if the dot product rounds to 1.000001.
@expects(true)
fn test_cone_direction_pdf_cosine_above_one() -> bool {
    return bits_within(cone_direction_pdf(1.000001, 0.5), 0x3ea2f97eu, 0x3ea2f988u);
}

// Tests for `stratified`. Each result needs one division, which WGSL allows 2.5
// ULP of error, so results are checked to within 3 ULP.

// Slice 2 of 4 with `u = 0.5` is the slice centre, 0.625 (bits `0x3f200000`).
// `u = 0` gives the slice's start, 0.5 (bits `0x3f000000`).
@expects(vec2<bool>(true))
fn test_stratified_values() -> vec2<bool> {
    return vec2(
            bits_within(stratified(2u, 4u, 0.5), 0x3f1ffffdu, 0x3f200003u),
            bits_within(stratified(2u, 4u, 0.0), 0x3efffffau, 0x3f000003u),
        );
}

// `3 + 0.99999994` rounds to `4.0` or just below, so the last slice may round to
// `1.0`; the result must still be below one and above 0.9999.
@expects(true)
fn test_stratified_top() -> bool {
    return within(stratified(3u, 4u, below_one), 0.9999, below_one);
}

// Every slice of 7 keeps its values between `index / 7` and `(index + 1) / 7`,
// widened by 1e-6 for rounding at the edges. The slice edges are literals.
@expects(true)
fn test_stratified_stays_in_slice() -> bool {
    let edges = array<f32, 8>(0.0, 0.142857, 0.285714, 0.428571, 0.571429, 0.714286, 0.857143, 1.0);
    var ok = true;
    for(var index = 0u; index < 7u; index++) {
        for(var k = 0u; k <= 4u; k++) {
            let value = stratified(index, 7u, min(f32(k) * 0.25, below_one));
            ok = ok && within(value, edges[index] - 0.000002, edges[index + 1u] + 0.000002);
        }
    }
    return ok;
}

// Tests for `categorical`: single-draw choice by weight.

// Weights (1, 0, 3, 0) sum to 4, splitting [0, 1) at 0.25. Draws at zero, just
// below and at the split, and just below one choose 0, 0, 2 and 2. The
// zero-weight categories 1 and 3 are never chosen.
@expects(vec4u(0u, 0u, 2u, 2u))
fn test_categorical_boundaries_vec4f() -> vec4u {
    let w = vec4f(1.0, 0.0, 3.0, 0.0);
    return vec4u(
            categorical_vec4f(0.0, w),
            categorical_vec4f(0.24999998509883880615234375, w),
            categorical_vec4f(0.25, w),
            categorical_vec4f(below_one, w),
        );
}

// Weights whose running totals round, and a single positive weight in the last
// or first lane: the largest draw still returns a valid, positive-weight
// category, never the lane count.
@expects(vec4u(3u, 3u, 0u, 3u))
fn test_categorical_largest_draw_vec4f() -> vec4u {
    return vec4u(
            categorical_vec4f(below_one, vec4f(0.1, 0.2, 0.3, 0.4)),
            categorical_vec4f(below_one, vec4f(0.0, 0.0, 0.0, 2.0)),
            categorical_vec4f(below_one, vec4f(5.0, 0.0, 0.0, 0.0)),
            categorical_vec4f(0.0, vec4f(0.0, 0.0, 0.0, 0.5)),
        );
}

// `u = 1` reaches the end of the last range, so it takes the fallback: the last
// positive-weight category, skipping trailing zero weights, never the lane count.
@expects(vec3u(2u, 0u, 1u))
fn test_categorical_u_one() -> vec3u {
    return vec3u(
            categorical_vec4f(1.0, vec4f(1.0, 0.0, 3.0, 0.0)),
            categorical_vec3f(1.0, vec3f(2.0, 0.0, 0.0)),
            categorical_vec2f(1.0, vec2f(1.0, 3.0)),
        );
}

// Weights (1, 3 * 2^-25, 2^-24, 2^-30) have running totals that round, so a
// total formed in a different order can fall below the last running total. With
// `u = 1` the result must still be the last category, 3.
@expects(3u)
fn test_categorical_u_one_rounded_totals() -> u32 {
    return categorical_vec4f(
            1.0,
            vec4f(1.0, 8.940696716308594e-8, 5.9604644775390625e-8, 9.313225746154785e-10),
        );
}

// Weights at the smallest normal value, 2^-126, still count: `u = 0` gives 1,
// `u = 0.75` (a goal of 1.5 * 2^-126) gives 2, and `u = 1` gives 2. Category 0
// has zero weight and is never chosen.
@expects(vec3u(1u, 2u, 2u))
fn test_categorical_smallest_normal_weights() -> vec3u {
    let w = vec3f(0.0, 1.1754943508222875e-38, 1.1754943508222875e-38);
    return vec3u(categorical_vec3f(0.0, w), categorical_vec3f(0.75, w), categorical_vec3f(1.0, w));
}

// Weights (2, 1, 1) split [0, 1) at 0.5 and 0.75.
@expects(vec4u(0u, 1u, 1u, 2u))
fn test_categorical_vec3f() -> vec4u {
    let w = vec3f(2.0, 1.0, 1.0);
    return vec4u(
            categorical_vec3f(0.49999997, w),
            categorical_vec3f(0.5, w),
            categorical_vec3f(0.74999994, w),
            categorical_vec3f(0.75, w),
        );
}

// Weights (1, 3) split [0, 1) at 0.25; a zero first weight always gives 1.
@expects(vec4u(0u, 1u, 1u, 1u))
fn test_categorical_vec2f() -> vec4u {
    return vec4u(
            categorical_vec2f(0.24999998509883880615234375, vec2f(1.0, 3.0)),
            categorical_vec2f(0.25, vec2f(1.0, 3.0)),
            categorical_vec2f(below_one, vec2f(1.0, 3.0)),
            categorical_vec2f(0.0, vec2f(0.0, 3.0)),
        );
}

// Tests for `categorical_conditional`: the first category whose draw is strictly
// below its probability.

// With probabilities (0.5, 0.25, 0.0, 1.0), each draw at or just below a
// boundary picks the expected category. Zero probability is never chosen.
@expects(vec4u(0u, 1u, 3u, 3u))
fn test_categorical_conditional_boundaries_vec4f() -> vec4u {
    let p = vec4f(0.5, 0.25, 0.0, 1.0);
    return vec4u(
            categorical_conditional_vec4f(vec4f(0.49999997, 0.9, 0.9, 0.9), p),
            categorical_conditional_vec4f(vec4f(0.5, 0.24999998509883880615234375, 0.9, 0.9), p),
            categorical_conditional_vec4f(vec4f(0.5, 0.25, 0.0, 0.0), p),
            categorical_conditional_vec4f(vec4f(0.9, 0.9, 0.9, below_one), p),
        );
}

// When no category accepts its draw, the result is the lane count.
@expects(vec3u(4u, 3u, 2u))
fn test_categorical_conditional_none_chosen() -> vec3u {
    return vec3u(
            categorical_conditional_vec4f(vec4f(0.5), vec4f(0.5, 0.25, 0.0, 0.5)),
            categorical_conditional_vec3f(vec3f(0.75), vec3f(0.75, 0.5, 0.25)),
            categorical_conditional_vec2f(vec2f(0.0), vec2f(0.0)),
        );
}

// Three categories with probabilities (0.25, 0.5, 1.0).
@expects(vec3u(0u, 1u, 2u))
fn test_categorical_conditional_vec3f() -> vec3u {
    let p = vec3f(0.25, 0.5, 1.0);
    return vec3u(
            categorical_conditional_vec3f(vec3f(0.0, 0.9, 0.9), p),
            categorical_conditional_vec3f(vec3f(0.25, 0.49999997, 0.9), p),
            categorical_conditional_vec3f(vec3f(0.25, 0.5, below_one), p),
        );
}

// Two categories with probabilities (0.75, 1.0).
@expects(vec2u(0u, 1u))
fn test_categorical_conditional_vec2f() -> vec2u {
    let p = vec2f(0.75, 1.0);
    return vec2u(
            categorical_conditional_vec2f(vec2f(0.74999994, 0.0), p),
            categorical_conditional_vec2f(vec2f(0.75, below_one), p),
        );
}

// The module example: a generator chooses the triangle point and a hash chooses
// the nudge. The result stays within 0.1 of the triangle `a`, `b`, `c` on the
// plane `z = 0`, plus the 0.001 direction error.
fn scatter(index: u32, seed: u32, a: vec3f, b: vec3f, c: vec3f) -> vec3f {
    var rng = pcg32_from_seed(U64(vec2u(seed, index)));
    let u = vec2f(pcg32_next_f32(&rng), pcg32_next_f32(&rng));
    let point = triangle_point_3d(u, a, b, c);

    let bits = pcg3d(vec3u(index, seed, 0u));
    let direction = sphere_direction(hash_to_unit_vec2f(bits.xy));
    return point + 0.1 * hash_to_unit_f32(bits.z) * direction;
}

@expects(true)
fn test_module_example_stays_near_triangle() -> bool {
    var ok = true;
    for(var index = 0u; index < 32u; index++) {
        let p = scatter(index, 7u, vec3f(0.0), vec3f(1.0, 0.0, 0.0), vec3f(0.0, 1.0, 0.0));
        ok = ok && within_vec3f(p, vec3f(-0.1002), vec3f(1.1002, 1.1002, 0.1002))
            && within(p.x + p.y, -0.2, 1.15);
    }
    return ok;
}

// Mirror the module example. Rotate the sample to align `+z` with the unit
// surface normal and return its density in `w`.
fn diffuse_direction(u: vec2f, normal: vec3f) -> vec4f {
    let local = cosine_hemisphere_direction(u);
    return vec4f(orthonormal_basis(normal) * local, cosine_hemisphere_direction_pdf(local.z));
}

// For `u = (0.75, 0.5)`, the local direction is (0.866025, 0, 0.5). The
// rotation maps `+x` to (0.8, 0, -0.6) and `+z` to the normal (0.6, 0, 0.8).
// This gives (0.992820, 0, -0.119615), still 60° from the normal. Allow
// 0.001 for the direction and 1e-6 for the rounded density 0.5/π ≈ 0.159155.
@expects(vec2<bool>(true))
fn test_module_example_direction_and_density() -> vec2<bool> {
    let sample = diffuse_direction(vec2f(0.75, 0.5), vec3f(0.6, 0.0, 0.8));
    return vec2(
            near_vec3f(sample.xyz, vec3f(0.992820, 0.0, -0.119615)),
            near(sample.w, 0.159155, 0.000001),
        );
}

// On the 16 × 16 grid, check that each direction stays on the side of the
// surface the normal points toward. Multiplying the density by π should
// recover the cosine measured against that normal. Allow 0.002 for rounding
// in `cos`, `sin` and the rotation.
@expects(vec2<bool>(true))
fn test_module_example_density_follows_normal() -> vec2<bool> {
    let normal = vec3f(0.0, -0.8, 0.6);
    var above = true;
    var matches = true;
    for(var i = 0u; i < grid; i++) {
        for(var j = 0u; j < grid; j++) {
            let sample = diffuse_direction(grid_input(i, j), normal);
            let cos_theta = dot(normal, sample.xyz);
            above = above && within(cos_theta, 0.0, 1.001);
            matches = matches && near(sample.w * 3.14159265, cos_theta, 0.002);
        }
    }
    return vec2(above, matches);
}
