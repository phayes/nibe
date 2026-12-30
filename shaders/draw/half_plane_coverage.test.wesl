// Generated from src/shaders/draw/half_plane_coverage.test.wesl.j2. Do not edit.
// Coverage is the area of the unit pixel on the covered side of the line.
// Except for the table below, the expected areas come from measuring triangles
// and trapezoids by hand. `tol` is the documented error bound of 2^-20.

import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::draw::coverage::half_plane_coverage;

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

// To get the reference areas, clip the pixel square to the half-plane and apply
// the shoelace formula to the remaining vertices. Python's `fractions` module
// keeps both steps exact. All inputs are exact in `f32`.

@expects(true)
fn test_half_plane_coverage_clipped_polygon_1() -> bool {
    return near(half_plane_coverage(0.609375, vec2f(3.234375, 3.4375)), 0.3343242205, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_2() -> bool {
    return near(half_plane_coverage(-1.875, vec2f(3.140625, 0.84375)), 0.9974087894, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_3() -> bool {
    return near(half_plane_coverage(1.75, vec2f(-2.5625, -3.34375)), 0.0844683155, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_4() -> bool {
    return near(half_plane_coverage(2.21875, vec2f(2.328125, 3.234375)), 0.0210096294, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_5() -> bool {
    return near(half_plane_coverage(1.21875, vec2f(-1.484375, -3.765625)), 0.1768945185, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_6() -> bool {
    return near(half_plane_coverage(-2.71875, vec2f(-3.0, -3.0625)), 0.9946853741, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_7() -> bool {
    return near(half_plane_coverage(-0.390625, vec2f(-3.53125, 3.421875)), 0.6059497111, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_8() -> bool {
    return near(half_plane_coverage(1.140625, vec2f(3.046875, -0.875)), 0.1262019231, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_9() -> bool {
    return near(half_plane_coverage(0.65625, vec2f(-3.9375, -2.640625)), 0.3333362684, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_10() -> bool {
    return near(half_plane_coverage(-0.484375, vec2f(-2.671875, 0.0625)), 0.6812865497, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_11() -> bool {
    return near(half_plane_coverage(0.203125, vec2f(-2.890625, -2.28125)), 0.4297297297, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_12() -> bool {
    return near(half_plane_coverage(0.078125, vec2f(-2.28125, 0.640625)), 0.4657534247, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_13() -> bool {
    return near(half_plane_coverage(2.46875, vec2f(-2.9375, -3.734375)), 0.034276796, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_14() -> bool {
    return near(half_plane_coverage(-1.328125, vec2f(-4.0, -0.59375)), 0.83203125, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_15() -> bool {
    return near(half_plane_coverage(0.0, vec2f(-3.171875, 3.515625)), 0.5, tol);
}

@expects(true)
fn test_half_plane_coverage_clipped_polygon_16() -> bool {
    return near(half_plane_coverage(-0.3125, vec2f(-0.828125, 0.3125)), 0.8715801887, tol);
}

// The half-plane covers points where the value is zero or negative. For
// `x + 0.25`, that means `x <= -0.25`, the left quarter of the pixel.
@expects(vec4<bool>(true))
fn test_half_plane_coverage_axis_aligned() -> vec4<bool> {
    return vec4(
            near(half_plane_coverage(0.25, vec2f(1.0, 0.0)), 0.25, tol),
            near(half_plane_coverage(-0.25, vec2f(1.0, 0.0)), 0.75, tol),
            near(half_plane_coverage(0.25, vec2f(0.0, -1.0)), 0.25, tol),
            near(half_plane_coverage(-0.375, vec2f(0.0, 0.5)), 1.0, tol),
        );
}

// The line `x + y = -0.5` cuts off a triangle with two legs of length 0.5.
// Changing the signs of the gradient moves it to another corner without
// changing its area of 0.125.
@expects(vec4<bool>(true))
fn test_half_plane_coverage_every_corner() -> vec4<bool> {
    return vec4(
            near(half_plane_coverage(0.5, vec2f(1.0, 1.0)), 0.125, tol),
            near(half_plane_coverage(0.5, vec2f(-1.0, 1.0)), 0.125, tol),
            near(half_plane_coverage(0.5, vec2f(1.0, -1.0)), 0.125, tol),
            near(half_plane_coverage(-0.5, vec2f(-1.0, -1.0)), 0.875, tol),
        );
}

// For a gradient of `(3, 4)`, the value changes by at most
// `0.5 * (3 + 4) = 3.5` from the centre to a corner. Beyond that, coverage is
// exactly 0 or 1.
@expects(vec4f(0.0, 1.0, 0.0, 1.0))
fn test_half_plane_coverage_outside_pixel() -> vec4f {
    return vec4f(
            half_plane_coverage(4.0, vec2f(3.0, 4.0)),
            half_plane_coverage(-4.0, vec2f(3.0, 4.0)),
            half_plane_coverage(1000000.0, vec2f(1.0, 0.0)),
            half_plane_coverage(-1000000.0, vec2f(1.0, 0.0)),
        );
}

@expects(vec4f(1.0, 1.0, 0.0, 0.0))
fn test_half_plane_coverage_zero_gradient() -> vec4f {
    return vec4f(
            half_plane_coverage(-2.0, vec2f(0.0)),
            half_plane_coverage(0.0, vec2f(0.0)),
            half_plane_coverage(tiny, vec2f(0.0)),
            half_plane_coverage(3.0, vec2f(0.0)),
        );
}

// A slight tilt should barely change coverage, even if adding the smaller
// gradient component to the larger one rounds away the difference.
@expects(vec4<bool>(true))
fn test_half_plane_coverage_nearly_axis_aligned() -> vec4<bool> {
    return vec4(
            near(half_plane_coverage(0.25, vec2f(1.0, 1.0e-7)), 0.25, tol),
            near(half_plane_coverage(0.25, vec2f(1.0e-9, 1.0)), 0.25, tol),
            near(half_plane_coverage(0.5, vec2f(1.0, 5.0e-8)), 0.0, tol),
            near(half_plane_coverage(-0.5, vec2f(tiny, huge)), 0.5, tol),
        );
}

// Scaling both the value and the gradient to either limit should leave the same
// corner triangle.
@expects(vec2<bool>(true))
fn test_half_plane_coverage_scale() -> vec2<bool> {
    return vec2(
            near(half_plane_coverage(tiny, vec2f(2.0 * tiny)), 0.125, tol),
            near(half_plane_coverage(0.5 * huge, vec2f(huge)), 0.125, tol),
        );
}
