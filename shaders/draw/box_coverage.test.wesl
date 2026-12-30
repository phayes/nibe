// Generated from src/shaders/draw/box_coverage.test.wesl.j2. Do not edit.
// Expected values are products of side lengths worked out by hand. The inputs
// and results are exact in `f32`.

import nibe_gpu::draw::coverage::box_coverage;
import nibe_gpu::geom::box::{Box_2d_f32, box_empty_2d_f32};

// Each box reaches past a different corner of the pixel, and its two visible
// sides differ.
@expects(vec4f(0.375, 0.375, 0.09375, 0.65625))
fn test_box_coverage_corners() -> vec4f {
    return vec4f(
            box_coverage(Box_2d_f32(vec2f(-3.0, -0.25), vec2f(0.0, 2.0))),
            box_coverage(Box_2d_f32(vec2f(0.0, -5.0), vec2f(7.0, 0.25))),
            box_coverage(Box_2d_f32(vec2f(-1.0, -1.0), vec2f(-0.25, -0.125))),
            box_coverage(Box_2d_f32(vec2f(-0.375, -0.25), vec2f(100.0, 100.0))),
        );
}

// A box inside the pixel gives its own area, a box around it gives 1, and boxes
// that pass or only touch the pixel give 0.
@expects(vec4f(0.125, 1.0, 0.0, 0.0))
fn test_box_coverage_inside_around_outside() -> vec4f {
    return vec4f(
            box_coverage(Box_2d_f32(vec2f(-0.125, 0.0), vec2f(0.375, 0.25))),
            box_coverage(Box_2d_f32(vec2f(-0.5, -8.0), vec2f(1000.0, 0.5))),
            box_coverage(Box_2d_f32(vec2f(2.0, -1.0), vec2f(3.0, 1.0))),
            box_coverage(Box_2d_f32(vec2f(-1.0, 0.5), vec2f(1.0, 4.0))),
        );
}

// The pixel is up and to the left of the last box, so a missing clamp on both
// axes would give a positive area.
@expects(vec2f(0.0))
fn test_box_coverage_outside_on_both_axes() -> vec2f {
    return vec2f(
            box_coverage(Box_2d_f32(vec2f(-3.0, -3.0), vec2f(-2.0, -2.0))),
            box_coverage(Box_2d_f32(vec2f(1.0, -4.0), vec2f(2.0, -3.0))),
        );
}

// A box is empty when `low` is above `high` on either axis or on both.
@expects(vec4f(0.0))
fn test_box_coverage_empty() -> vec4f {
    return vec4f(
            box_coverage(box_empty_2d_f32()),
            box_coverage(Box_2d_f32(vec2f(0.25, -0.5), vec2f(-0.25, 0.5))),
            box_coverage(Box_2d_f32(vec2f(-0.5, 0.25), vec2f(0.5, -0.25))),
            box_coverage(Box_2d_f32(vec2f(0.25, 0.25), vec2f(-0.25, -0.25))),
        );
}

// Thin boxes give their true area, and boxes without a width give 0. The thin
// sides are 2^-30, and the second box is a quarter of a pixel long.
@expects(vec3f(9.313225746154785e-10, 2.3283064365386963e-10, 0.0))
fn test_box_coverage_thin() -> vec3f {
    return vec3f(
            box_coverage(Box_2d_f32(vec2f(0.0, -1.0), vec2f(9.313225746154785e-10, 1.0))),
            box_coverage(Box_2d_f32(vec2f(0.25, 0.0), vec2f(0.5, 9.313225746154785e-10))),
            box_coverage(Box_2d_f32(vec2f(0.25, -1.0), vec2f(0.25, 1.0))),
        );
}
