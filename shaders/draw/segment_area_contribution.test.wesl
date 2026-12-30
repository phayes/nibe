// Generated from src/shaders/draw/segment_area_contribution.test.wesl.j2. Do not edit.
// Unless stated otherwise, the expected values are signed areas calculated by
// hand. For x between -1 and 1, `tol` is the documented error bound of 2^-20.

import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::draw::coverage::segment_area_contribution;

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

// For the reference areas, clip the region between the edge and a vertical line
// left of the pixel to the pixel square. Apply the shoelace formula to the
// remaining vertices. Python's `fractions` module keeps both steps exact. The
// inputs are exact in `f32`. Endpoints up to 2 pixels from the centre double
// the error bound.

@expects(true)
fn test_segment_area_contribution_clipped_polygon_1() -> bool {
    return near(
            segment_area_contribution(vec2f(0.046875, 1.359375), vec2f(1.921875, 0.34375)),
            -0.15625,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_2() -> bool {
    return near(
            segment_area_contribution(vec2f(1.828125, -1.421875), vec2f(0.234375, -0.3125)),
            0.1629435221,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_3() -> bool {
    return near(
            segment_area_contribution(vec2f(1.28125, 1.5625), vec2f(-0.015625, -1.53125)),
            -0.9917168675,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_4() -> bool {
    return near(
            segment_area_contribution(vec2f(-1.640625, -0.59375), vec2f(0.25, 0.9375)),
            0.0178283187,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_5() -> bool {
    return near(
            segment_area_contribution(vec2f(1.59375, 0.640625), vec2f(-0.890625, -1.734375)),
            -0.9952769527,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_6() -> bool {
    return near(
            segment_area_contribution(vec2f(-1.859375, 1.796875), vec2f(0.859375, 0.484375)),
            -0.015625,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_7() -> bool {
    return near(
            segment_area_contribution(vec2f(-1.46875, 0.484375), vec2f(0.546875, -0.921875)),
            -0.0682080646,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_8() -> bool {
    return near(
            segment_area_contribution(vec2f(-1.421875, -1.40625), vec2f(1.609375, 0.9375)),
            0.7826594549,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_9() -> bool {
    return near(
            segment_area_contribution(vec2f(-1.65625, -0.96875), vec2f(0.71875, 0.8125)),
            0.2412516276,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_10() -> bool {
    return near(
            segment_area_contribution(vec2f(-1.28125, -1.078125), vec2f(0.046875, 1.328125)),
            0.0073039359,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_11() -> bool {
    return near(
            segment_area_contribution(vec2f(1.6875, -1.34375), vec2f(-1.765625, 0.46875)),
            0.0882892534,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_12() -> bool {
    return near(
            segment_area_contribution(vec2f(-1.109375, 1.96875), vec2f(1.875, 0.03125)),
            -0.46875,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_13() -> bool {
    return near(
            segment_area_contribution(vec2f(-0.96875, 0.46875), vec2f(0.203125, -0.4375)),
            -0.1911621094,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_14() -> bool {
    return near(
            segment_area_contribution(vec2f(-0.203125, -0.328125), vec2f(0.359375, 0.765625)),
            0.4221958705,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_15() -> bool {
    return near(
            segment_area_contribution(vec2f(0.984375, -0.046875), vec2f(0.296875, 0.609375)),
            0.54313336,
            2.0 * tol,
        );
}

@expects(true)
fn test_segment_area_contribution_clipped_polygon_16() -> bool {
    return near(
            segment_area_contribution(vec2f(0.0, -0.21875), vec2f(0.71875, -0.203125)),
            0.0129076087,
            2.0 * tol,
        );
}

// Upward edges are positive. The area to the left of `x = 0.25` is 0.75.
@expects(vec4<bool>(true))
fn test_segment_area_contribution_vertical() -> vec4<bool> {
    return vec4(
            near(segment_area_contribution(vec2f(0.25, -3.0), vec2f(0.25, 3.0)), 0.75, tol),
            near(segment_area_contribution(vec2f(0.25, 3.0), vec2f(0.25, -3.0)), -0.75, tol),
            near(segment_area_contribution(vec2f(0.25, 0.0), vec2f(0.25, 0.25)), 0.1875, tol),
            near(segment_area_contribution(vec2f(-0.25, 0.125), vec2f(-0.25, 9.0)), 0.09375, tol),
        );
}

// An edge to the right contributes the full pixel width for every row it spans.
// Edges to the left, above or below contribute nothing, as do horizontal edges.
@expects(array<f32, 7>(1.0, -0.5, 0.0, 0.0, 0.0, 0.0, 0.0))
fn test_segment_area_contribution_outside_pixel() -> array<f32, 7> {
    return array<f32, 7>(
            segment_area_contribution(vec2f(2.0, -3.0), vec2f(8.0, 4.0)),
            segment_area_contribution(vec2f(4.0, 0.25), vec2f(3.0, -0.25)),
            segment_area_contribution(vec2f(-2.0, -3.0), vec2f(-0.5, 4.0)),
            segment_area_contribution(vec2f(-1.0, 0.5), vec2f(1.0, 2.0)),
            segment_area_contribution(vec2f(1.0, -7.0), vec2f(-1.0, -0.5)),
            segment_area_contribution(vec2f(-1.0, 0.25), vec2f(1.0, 0.25)),
            segment_area_contribution(vec2f(0.25, 0.25), vec2f(0.25, 0.25)),
        );
}

// The edge moves only 2^-19 pixels sideways as it crosses the pixel's left
// side. The area to its left is a triangle 2^-20 wide and 0.5 high.
@expects(true)
fn test_segment_area_contribution_nearly_vertical() -> bool {
    let shift = 9.5367431640625e-7;
    let area = segment_area_contribution(vec2f(-0.5 - shift, -0.5), vec2f(-0.5 + shift, 0.5));
    return near(area * 4194304.0, 1.0, tol);
}

// The line `y = x + 0.25` leaves a right triangle with legs of length 0.75 on
// its left. Both endpoints are about 1000 pixels away, so the error bound grows
// with that distance.
@expects(vec2<bool>(true))
fn test_segment_area_contribution_long() -> vec2<bool> {
    let a = vec2f(-1000.0, -999.75);
    let b = vec2f(1000.0, 1000.25);
    return vec2(
            near(segment_area_contribution(a, b), 0.28125, 1000.0 * tol),
            near(segment_area_contribution(b, a), -0.28125, 1000.0 * tol),
        );
}

// One endpoint is close to the pixel, so the usual tolerance still applies.
// Measuring from the distant endpoint could introduce an error of about 1e-5.
// The expected areas use the same exact clipping as the table above.
@expects(vec4<bool>(true))
fn test_segment_area_contribution_long_with_near_end() -> vec4<bool> {
    let far = vec2f(-701.3125, -1003.6875);
    return vec4(
            near(segment_area_contribution(far, vec2f(0.25, 0.75)), 0.2369967928, tol),
            near(segment_area_contribution(vec2f(0.25, 0.75), far), -0.2369967928, tol),
            near(segment_area_contribution(far, vec2f(0.125, 0.625)), 0.2069782964, tol),
            near(segment_area_contribution(vec2f(0.125, 0.625), far), -0.2069782964, tol),
        );
}

// All three edges stay to the left, so they contribute zero. Interpolating from
// so far away can misplace an edge by several pixels. The last two start just
// below the pixel at the largest `f32` less than -0.5.
@expects(vec3f(0.0))
fn test_segment_area_contribution_long_to_the_left() -> vec3f {
    return vec3f(
            segment_area_contribution(vec2f(-67108864.0, -67108864.0), vec2f(-1.0, 0.5)),
            segment_area_contribution(
                vec2f(-0.75, -0.5000000596046448),
                vec2f(-33046532.0, 0.3060712516307831),
            ),
            segment_area_contribution(
                vec2f(-0.5, -0.5000000596046448),
                vec2f(-208894864.0, 0.2053515613079071),
            ),
        );
}

fn triangle_area(a: vec2f, b: vec2f, c: vec2f) -> f32 {
    return segment_area_contribution(a, b) + segment_area_contribution(b, c)
        + segment_area_contribution(c, a);
}

// The small triangle covers `0.625 * 0.5 / 2 = 0.15625`. Reversing its corners
// reverses the sign. The large triangle covers the whole pixel and the shifted
// triangle misses it. Each tolerance allows for errors from all three edges.
@expects(vec4<bool>(true))
fn test_segment_area_contribution_closed_triangle() -> vec4<bool> {
    let a = vec2f(-0.25, -0.375);
    let b = vec2f(0.375, -0.375);
    let c = vec2f(0.125, 0.125);
    return vec4(
            near(triangle_area(a, b, c), 0.15625, 3.0 * tol),
            near(triangle_area(a, c, b), -0.15625, 3.0 * tol),
            near(
                triangle_area(vec2f(-8.0, -6.0), vec2f(8.0, -6.0), vec2f(0.0, 9.0)),
                1.0,
                24.0 * tol,
            ),
            near(
                triangle_area(a + vec2f(2.0, 0.0), b + vec2f(2.0, 0.0), c + vec2f(2.0, 0.0)),
                0.0,
                9.0 * tol,
            ),
        );
}

// Across the 8 by 8 grid, each pixel's coverage should lie between 0 and 1. The
// sum should equal the triangle's area,
// `0.5 * (6.5 * 5.25 - 2.25 * 0.75) = 16.21875`. The tolerance of 0.001 allows
// for rounding in 192 edge contributions while remaining much smaller than one
// pixel.
@expects(vec3<bool>(true))
fn test_segment_area_contribution_pixel_grid() -> vec3<bool> {
    var total = 0.0;
    var least = 0.0;
    var most = 0.0;
    for(var i = 0u; i < 64u; i++) {
        let centre = vec2f(f32(i % 8u), f32(i / 8u)) + 0.5;
        let area = triangle_area(
                vec2f(0.25, 0.5) - centre,
                vec2f(6.75, 1.25) - centre,
                vec2f(2.5, 5.75) - centre,
            );
        total += area;
        least = min(least, area);
        most = max(most, area);
    }
    return vec3(
            near(total, 16.21875, 0.001),
            near(least, 0.0, 24.0 * tol),
            near(most, 1.0, 24.0 * tol),
        );
}
