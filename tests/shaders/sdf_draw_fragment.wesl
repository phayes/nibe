import nibe_gpu::sdf::draw::{sdf_fill_coverage_fwidth, sdf_stroke_coverage_fwidth};
import nibe_gpu::sdf::primitives::sdf_circle;

// Draws a disc with an outline, calling both `fwidth` variants in uniform
// control flow.
@fragment
fn main(@location(0) uv: vec2f) -> @location(0) vec4f {
    let distance = sdf_circle(uv - vec2f(0.5), 0.3);
    let disc = sdf_fill_coverage_fwidth(distance);
    let outline = sdf_stroke_coverage_fwidth(distance, 0.01);
    let colour = mix(mix(vec3f(1.0), vec3f(0.9, 0.5, 0.1), disc), vec3f(0.3, 0.1, 0.0), outline);
    return vec4f(colour, 1.0);
}
