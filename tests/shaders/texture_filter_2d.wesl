import nibe_gpu::filtering::convolution::{convolve_2d, correlate_2d};
import nibe_gpu::filtering::texture::{
    binomial7_x_2d_f32,
    binomial7_y_2d_f32,
};

@group(0) @binding(0) var src: texture_2d<f32>;
@group(0) @binding(1) var dst: texture_storage_2d<rgba32float, write>;
@group(0) @binding(2) var<storage, read> weights: array<f32>;

@compute @workgroup_size(16, 8)
fn x(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xy;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, binomial7_x_2d_f32(src, vec2i(p), 0u));
}

@compute @workgroup_size(16, 8)
fn y(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xy;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, binomial7_y_2d_f32(src, vec2i(p), 0u));
}

@compute @workgroup_size(16, 8)
fn convolve(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xy;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, convolve_2d(src, vec2i(p), 0u, &weights, vec2u(7)));
}

@compute @workgroup_size(16, 8)
fn correlate(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xy;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, correlate_2d(src, vec2i(p), 0u, &weights, vec2u(7)));
}
