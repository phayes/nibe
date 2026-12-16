import nibe_gpu::filtering::convolution::{convolve_3d, correlate_3d};
import nibe_gpu::filtering::texture::{
    binomial7_x_3d_f32,
    binomial7_y_3d_f32,
    binomial7_z_3d_f32,
};

@group(0) @binding(0) var src: texture_3d<f32>;
@group(0) @binding(1) var dst: texture_storage_3d<rgba32float, write>;
@group(0) @binding(2) var<storage, read> weights: array<f32>;

@compute @workgroup_size(8, 4, 4)
fn x(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xyz;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, binomial7_x_3d_f32(src, vec3i(p), 0u));
}

@compute @workgroup_size(8, 4, 4)
fn y(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xyz;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, binomial7_y_3d_f32(src, vec3i(p), 0u));
}

@compute @workgroup_size(8, 4, 4)
fn z(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xyz;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, binomial7_z_3d_f32(src, vec3i(p), 0u));
}

@compute @workgroup_size(8, 4, 4)
fn convolve(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xyz;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, convolve_3d(src, vec3i(p), 0u, &weights, vec3u(7)));
}

@compute @workgroup_size(8, 4, 4)
fn correlate(@builtin(global_invocation_id) id: vec3u) {
    let p = id.xyz;
    if any(p >= textureDimensions(src)) { return; }
    textureStore(dst, p, correlate_3d(src, vec3i(p), 0u, &weights, vec3u(7)));
}
