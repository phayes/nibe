import nibe_gpu::draw::pattern::{checkerboard_coverage, grid_coverage, stripe_coverage};

// Draw a checkerboard with grid lines and a dashed stripe. Compute derivatives
// in uniform control flow so every fragment contributes, then call
// `stripe_coverage` only for fragments in the stripe.
@fragment
fn main(@location(0) uv: vec2f) -> @location(0) vec4f {
    let position = uv * 8.0;
    let dx = dpdx(position);
    let dy = dpdy(position);
    let footprint = vec2f(length(vec2f(dx.x, dy.x)), length(vec2f(dx.y, dy.y)));

    let checks = checkerboard_coverage(position, footprint);
    let lines = grid_coverage(position, vec2f(0.05), footprint);
    var colour = mix(mix(vec3f(0.2), vec3f(0.8), checks), vec3f(0.0), lines);
    if uv.y < 0.1 {
        let dashes = stripe_coverage(position.x, 0.6, footprint.x);
        colour = mix(colour, vec3f(0.9, 0.5, 0.1), dashes);
    }
    return vec4f(colour, 1.0);
}
