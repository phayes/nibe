// Generated from src/shaders/sdf/draw.test.wesl.j2. Do not edit.
// Expected values inside an edge are `3t^2 - 2t^3` evaluated by hand, with
// `t = (x + smoothing / 2) / smoothing`, where `x` is `-distance` for a fill.
// With `smoothing = 4`, `x = 1` gives `0.84375` and `x = -1` gives `0.15625`,
// so a flipped sign fails. A stroke is the fill at `distance - half_width`
// minus the fill at `distance + half_width`.
//
// The division may carry up to 2.5 ULP of error, which the curve scales by at
// most its largest slope, 1.5. That is under 3e-7 per fill; a stroke or a sum
// of two fills adds two such errors and one rounding, still under 1e-6. Each
// tolerance check uses `near` with a tolerance of 1e-6, so a NaN result fails.
// Results beyond an edge are exact.
//
// The `fwidth` variants work only in fragment shaders, so these compute tests
// can't call them; `tests/shaders/sdf_draw_fragment.wesl` compiles them.

import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::sdf::draw::{sdf_fill_coverage_f32, sdf_stroke_coverage_f32};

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

const tol = 0.000001;

// Beyond the edge, from `distance = -2` inwards and `2` outwards, coverage is
// exactly `1` inside and `0` outside.
@expects(vec4f(1.0, 1.0, 0.0, 0.0))
fn test_sdf_fill_coverage_beyond_edge_f32() -> vec4f {
    return vec4f(
            sdf_fill_coverage_f32(-10.0, 4.0),
            sdf_fill_coverage_f32(-2.0, 4.0),
            sdf_fill_coverage_f32(2.0, 4.0),
            sdf_fill_coverage_f32(10.0, 4.0),
        );
}

// Inside the edge, coverage is higher on the inner side and `0.5` on the surface.
@expects(vec3<bool>(true))
fn test_sdf_fill_coverage_edge_f32() -> vec3<bool> {
    return vec3(
            near(sdf_fill_coverage_f32(-1.0, 4.0), 0.84375, tol),
            near(sdf_fill_coverage_f32(0.0, 4.0), 0.5, tol),
            near(sdf_fill_coverage_f32(1.0, 4.0), 0.15625, tol),
        );
}

// The edge spans `smoothing` in distance units: with `smoothing = 0.5`, a
// distance of `0.25` is already fully outside and `-0.125` gives `t = 0.75`.
@expects(vec3<bool>(true))
fn test_sdf_fill_coverage_scales_with_smoothing_f32() -> vec3<bool> {
    return vec3(
            sdf_fill_coverage_f32(0.25, 0.5) == 0.0,
            sdf_fill_coverage_f32(-0.25, 0.5) == 1.0,
            near(sdf_fill_coverage_f32(-0.125, 0.5), 0.84375, tol),
        );
}

// The edge is centred on the surface: coverage at `distance` and `-distance`
// adds up to `1`. Distances that aren't simple fractions of `smoothing` make
// an off-centre edge fail here even where the hand-computed values above
// would not show it.
@expects(vec4<bool>(true))
fn test_sdf_fill_coverage_symmetric_f32() -> vec4<bool> {
    return vec4(
            near(sdf_fill_coverage_f32(0.3, 4.0) + sdf_fill_coverage_f32(-0.3, 4.0), 1.0, tol),
            near(sdf_fill_coverage_f32(1.7, 4.0) + sdf_fill_coverage_f32(-1.7, 4.0), 1.0, tol),
            near(sdf_fill_coverage_f32(0.01, 0.1) + sdf_fill_coverage_f32(-0.01, 0.1), 1.0, tol),
            near(sdf_fill_coverage_f32(0.049, 0.1) + sdf_fill_coverage_f32(-0.049, 0.1), 1.0, tol),
        );
}

// With `half_width = 3` and `smoothing = 4`, the line is fully covered for
// `abs(distance) <= 1` and uncovered for `abs(distance) >= 5`, on both sides
// of the surface.
@expects(array<f32, 6>(1.0, 1.0, 1.0, 0.0, 0.0, 0.0))
fn test_sdf_stroke_coverage_beyond_edges_f32() -> array<f32, 6> {
    return array<f32, 6>(
            sdf_stroke_coverage_f32(0.0, 3.0, 4.0),
            sdf_stroke_coverage_f32(1.0, 3.0, 4.0),
            sdf_stroke_coverage_f32(-1.0, 3.0, 4.0),
            sdf_stroke_coverage_f32(5.0, 3.0, 4.0),
            sdf_stroke_coverage_f32(-5.0, 3.0, 4.0),
            sdf_stroke_coverage_f32(20.0, 3.0, 4.0),
        );
}

// Each edge of the line is centred `half_width` from the surface, inside and
// outside the shape.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_sdf_stroke_coverage_edges_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(sdf_stroke_coverage_f32(2.0, 3.0, 4.0), 0.84375, tol),
            near(sdf_stroke_coverage_f32(3.0, 3.0, 4.0), 0.5, tol),
            near(sdf_stroke_coverage_f32(4.0, 3.0, 4.0), 0.15625, tol),
            near(sdf_stroke_coverage_f32(-2.0, 3.0, 4.0), 0.84375, tol),
            near(sdf_stroke_coverage_f32(-3.0, 3.0, 4.0), 0.5, tol),
            near(sdf_stroke_coverage_f32(-4.0, 3.0, 4.0), 0.15625, tol),
        );
}

// A line of zero width gives exactly `0`, on the surface and either side of it.
@expects(vec3f(0.0))
fn test_sdf_stroke_coverage_zero_width_f32() -> vec3f {
    return vec3f(
            sdf_stroke_coverage_f32(0.0, 0.0, 4.0),
            sdf_stroke_coverage_f32(1.0, 0.0, 4.0),
            sdf_stroke_coverage_f32(-1.0, 0.0, 4.0),
        );
}

// A very thin line never gives negative coverage, although rounding can make
// the shrunk shape's fill exceed the grown one's by a few ULP. The sweep covers
// distances across the whole edge and several widths near 3e-8.
@expects(true)
fn test_sdf_stroke_coverage_thin_line_nonnegative_f32() -> bool {
    var lowest = 1.0;
    for(var i = 0u; i < 4096u; i++) {
        let distance = (f32(i) / 4096.0 - 0.5) * 3.9;
        let half_width = bitcast<f32>(0x33000000u + (i % 64u));
        lowest = min(lowest, sdf_stroke_coverage_f32(distance, half_width, 4.0));
    }
    return lowest >= 0.0;
}

// A line narrower than `smoothing` fades out. With `half_width = 1` and
// `smoothing = 4`, coverage on the surface is `0.84375 - 0.15625 = 0.6875`.
// At `distance = -1` the two fills are `fill(-2) = 1` and `fill(0) = 0.5`, so
// coverage is `0.5`; at `distance = 2` they are `fill(1) = 0.15625` and
// `fill(3) = 0`.
@expects(vec3<bool>(true))
fn test_sdf_stroke_coverage_thin_line_f32() -> vec3<bool> {
    return vec3(
            near(sdf_stroke_coverage_f32(0.0, 1.0, 4.0), 0.6875, tol),
            near(sdf_stroke_coverage_f32(-1.0, 1.0, 4.0), 0.5, tol),
            near(sdf_stroke_coverage_f32(2.0, 1.0, 4.0), 0.15625, tol),
        );
}
