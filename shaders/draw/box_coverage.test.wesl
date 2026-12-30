// Generated from src/shaders/draw/box_coverage.test.wesl.j2. Do not edit.
// The expected area is the width of the box inside the pixel times its height
// inside the pixel. These hand calculations and their inputs are exact in
// `f32`.

import nibe_gpu::draw::coverage::box_coverage;
import nibe_gpu::geom::box::{Box_2d_f32, box_empty_2d_f32};

// Each box covers a different corner of the pixel. The covered rectangle has
// unequal sides.
@expects(vec4f(0.375, 0.375, 0.09375, 0.65625))
fn test_box_coverage_corners() -> vec4f {
    return vec4f(
            box_coverage(Box_2d_f32(vec2f(-3.0, -0.25), vec2f(0.0, 2.0))),
            box_coverage(Box_2d_f32(vec2f(0.0, -5.0), vec2f(7.0, 0.25))),
            box_coverage(Box_2d_f32(vec2f(-1.0, -1.0), vec2f(-0.25, -0.125))),
            box_coverage(Box_2d_f32(vec2f(-0.375, -0.25), vec2f(100.0, 100.0))),
        );
}

// A box entirely inside the pixel covers its own area. A box containing the
// pixel covers 1. A box that misses the pixel or just touches it covers 0.
@expects(vec4f(0.125, 1.0, 0.0, 0.0))
fn test_box_coverage_inside_around_outside() -> vec4f {
    return vec4f(
            box_coverage(Box_2d_f32(vec2f(-0.125, 0.0), vec2f(0.375, 0.25))),
            box_coverage(Box_2d_f32(vec2f(-0.5, -8.0), vec2f(1000.0, 0.5))),
            box_coverage(Box_2d_f32(vec2f(2.0, -1.0), vec2f(3.0, 1.0))),
            box_coverage(Box_2d_f32(vec2f(-1.0, 0.5), vec2f(1.0, 4.0))),
        );
}

// Both boxes miss the pixel on both axes. Multiplying two negative overlaps
// would incorrectly give a positive area.
@expects(vec2f(0.0))
fn test_box_coverage_outside_on_both_axes() -> vec2f {
    return vec2f(
            box_coverage(Box_2d_f32(vec2f(-3.0, -3.0), vec2f(-2.0, -2.0))),
            box_coverage(Box_2d_f32(vec2f(1.0, -4.0), vec2f(2.0, -3.0))),
        );
}

// A box is empty if `low` exceeds `high` on either axis.
@expects(vec4f(0.0))
fn test_box_coverage_empty() -> vec4f {
    return vec4f(
            box_coverage(box_empty_2d_f32()),
            box_coverage(Box_2d_f32(vec2f(0.25, -0.5), vec2f(-0.25, 0.5))),
            box_coverage(Box_2d_f32(vec2f(-0.5, 0.25), vec2f(0.5, -0.25))),
            box_coverage(Box_2d_f32(vec2f(0.25, 0.25), vec2f(-0.25, -0.25))),
        );
}

// The first two boxes are 2^-30 pixels thick. One spans the pixel and the other
// spans a quarter of it. Only the box with zero width has zero area.
@expects(vec3f(9.313225746154785e-10, 2.3283064365386963e-10, 0.0))
fn test_box_coverage_thin() -> vec3f {
    return vec3f(
            box_coverage(Box_2d_f32(vec2f(0.0, -1.0), vec2f(9.313225746154785e-10, 1.0))),
            box_coverage(Box_2d_f32(vec2f(0.25, 0.0), vec2f(0.5, 9.313225746154785e-10))),
            box_coverage(Box_2d_f32(vec2f(0.25, -1.0), vec2f(0.25, 1.0))),
        );
}
