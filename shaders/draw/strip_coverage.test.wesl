// Generated from src/shaders/draw/strip_coverage.test.wesl.j2. Do not edit.
// Except for the table below, the expected areas come from measuring the
// rectangles, triangles and trapezoids inside a unit pixel by hand. `tol` is
// the documented error bound of 2^-20.

import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::draw::coverage::strip_coverage;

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

const tol = 9.5367431640625e-7;

// 2^-60 and 2^60, the ends of the supported range.
const tiny = 8.673617379884035e-19;
const huge = 1.152921504606847e18;

// To get the reference areas, clip the pixel square to both edges of the strip
// and apply the shoelace formula to the remaining vertices. Python's
// `fractions` module keeps both steps exact. All inputs are exact in `f32`.

@expects(true)
fn test_strip_coverage_clipped_polygon_1() -> bool {
    return near(strip_coverage(-0.34375, vec2f(-2.609375, 0.96875), 1.890625), 0.9883982036, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_2() -> bool {
    return near(strip_coverage(-1.9375, vec2f(2.546875, -2.125), 0.03125), 0.004601227, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_3() -> bool {
    return near(strip_coverage(-2.53125, vec2f(-2.390625, -3.828125), 1.71875), 0.2882352941, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_4() -> bool {
    return near(strip_coverage(2.453125, vec2f(3.78125, -1.171875), 0.5), 0.030915978, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_5() -> bool {
    return near(strip_coverage(2.84375, vec2f(3.15625, -0.953125), 0.953125), 0.0044737056, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_6() -> bool {
    return near(strip_coverage(-2.078125, vec2f(2.703125, 2.125), 1.15625), 0.1938169415, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_7() -> bool {
    return near(strip_coverage(-1.328125, vec2f(0.859375, -3.6875), 0.515625), 0.250529661, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_8() -> bool {
    return near(strip_coverage(-2.671875, vec2f(2.296875, -2.40625), 0.84375), 0.0247868628, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_9() -> bool {
    return near(strip_coverage(-0.9375, vec2f(-0.59375, 3.0625), 1.9375), 0.8265306122, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_10() -> bool {
    return near(strip_coverage(-1.34375, vec2f(-2.8125, -2.5625), 0.0625), 0.0233062331, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_11() -> bool {
    return near(strip_coverage(-0.03125, vec2f(-3.765625, 1.890625), 1.625), 0.7965433284, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_12() -> bool {
    return near(strip_coverage(1.59375, vec2f(-1.96875, 3.734375), 0.921875), 0.3124086803, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_13() -> bool {
    return near(strip_coverage(2.015625, vec2f(2.171875, -1.078125), 0.78125), 0.0325826295, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_14() -> bool {
    return near(strip_coverage(1.828125, vec2f(2.203125, 3.71875), 1.375), 0.3781512605, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_15() -> bool {
    return near(strip_coverage(-2.171875, vec2f(2.734375, -3.25), 1.140625), 0.2163495879, tol);
}

@expects(true)
fn test_strip_coverage_clipped_polygon_16() -> bool {
    return near(strip_coverage(-1.09375, vec2f(-3.390625, 0.078125), 1.125), 0.5092165899, tol);
}

// `half_width` uses the same units as `value`. At 2 units per pixel, a half
// width of 0.25 gives a full width of 0.25 pixels. Only half of the last strip
// lies inside the pixel because it runs along the pixel edge.
@expects(vec4<bool>(true))
fn test_strip_coverage_axis_aligned() -> vec4<bool> {
    return vec4(
            near(strip_coverage(0.0, vec2f(1.0, 0.0), 0.125), 0.25, tol),
            near(strip_coverage(0.25, vec2f(0.0, 2.0), 0.25), 0.25, tol),
            near(strip_coverage(0.0, vec2f(1.0, 0.0), 0.5), 1.0, tol),
            near(strip_coverage(-0.5, vec2f(0.0, 1.0), 0.125), 0.125, tol),
        );
}

// `abs(x + y) <= 0.5` leaves two triangles uncovered, each of area 0.125.
// Adding 0.5 to `x + y` puts one edge through a corner and the other through
// the centre.
@expects(vec2<bool>(true))
fn test_strip_coverage_diagonal() -> vec2<bool> {
    return vec2(
            near(strip_coverage(0.0, vec2f(1.0, 1.0), 0.5), 0.75, tol),
            near(strip_coverage(0.5, vec2f(1.0, -1.0), 0.5), 0.5, tol),
        );
}

// Divide coverage by `half_width` (2^-30) to check the proportions of very thin
// strips. The first spans the pixel and shifts sideways by 1/4 pixel, giving an
// area of `2 * half_width`. The other two cross opposite corners along half a
// diagonal, each covering `half_width`. The checks allow at most 2^-20 relative
// error.
@expects(vec3<bool>(true))
fn test_strip_coverage_thin() -> vec3<bool> {
    let half_width = 9.313225746154785e-10;
    let per_half_width = 1073741824.0;
    let across = strip_coverage(0.3, vec2f(1.0, 0.25), half_width);
    let corner = strip_coverage(0.5, vec2f(1.0, 1.0), half_width);
    let mirrored = strip_coverage(-0.5, vec2f(1.0, 1.0), half_width);
    return vec3(
            near(across * per_half_width, 2.0, tol),
            near(corner * per_half_width, 1.0, tol),
            near(mirrored * per_half_width, 1.0, tol),
        );
}

// Only one edge crosses the pixel. Solving `1000.25 + 0.75 * x = 1000` gives
// `x = -1/3`, so the strip covers the left sixth. Dividing 1000.25 by the
// gradient first would lose more than `tol`.
@expects(true)
fn test_strip_coverage_wide() -> bool {
    return near(strip_coverage(1000.25, vec2f(0.75, 0.0), 1000.0), 0.1666666667, tol);
}

@expects(vec4f(1.0, 0.0, 0.0, 0.0))
fn test_strip_coverage_inside_and_outside() -> vec4f {
    return vec4f(
            strip_coverage(10.0, vec2f(3.0, 4.0), 100.0),
            strip_coverage(10.0, vec2f(3.0, 4.0), 2.0),
            strip_coverage(-10.0, vec2f(3.0, 4.0), 2.0),
            strip_coverage(1000000.0, vec2f(1.0, 0.0), 2.0),
        );
}

// A strip of zero width covers no area, even through the centre, across a
// corner, through a corner or along a side.
@expects(vec4f(0.0))
fn test_strip_coverage_zero_width() -> vec4f {
    return vec4f(
            strip_coverage(0.0, vec2f(1.0, 0.3), 0.0),
            strip_coverage(0.6, vec2f(1.0, 0.7), 0.0),
            strip_coverage(1.0, vec2f(1.0, 1.0), 0.0),
            strip_coverage(0.5, vec2f(1.0, 0.0), 0.0),
        );
}

@expects(array<f32, 5>(1.0, 1.0, 0.0, 0.0, 0.0))
fn test_strip_coverage_zero_gradient() -> array<f32, 5> {
    return array<f32, 5>(
            strip_coverage(-2.0, vec2f(0.0), 3.0),
            strip_coverage(3.0, vec2f(0.0), 3.0),
            strip_coverage(-4.0, vec2f(0.0), 3.0),
            strip_coverage(4.0, vec2f(0.0), 3.0),
            strip_coverage(0.0, vec2f(0.0), 0.0),
        );
}

// `abs(x + y) <= 0.5` at the ends of the supported range.
@expects(vec2<bool>(true))
fn test_strip_coverage_scale() -> vec2<bool> {
    return vec2(
            near(strip_coverage(0.0, vec2f(2.0 * tiny), tiny), 0.75, tol),
            near(strip_coverage(0.0, vec2f(huge), 0.5 * huge), 0.75, tol),
        );
}
