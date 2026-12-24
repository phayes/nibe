import nibe_gpu::filtering::gaussian::{
    gaussian_blur_x_2d, gaussian_blur_y_2d,
    gaussian_blur_x_3d, gaussian_blur_y_3d, gaussian_blur_z_3d,
    gaussian_kernel, gaussian_weight,
};
import nibe_gpu::sampling::load::load_wrapped_2d_f32;

@group(0) @binding(0) var src: texture_2d<f32>;
@group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;
@group(0) @binding(2) var<uniform> sigma: f32;
@group(0) @binding(3) var volume: texture_3d<f32>;

// Each probe packs texel coordinates into `xyz` and the mip level into `w`.
@group(0) @binding(4) var<storage, read> probes: array<vec4i>;

// One filtered texel per probe.
@group(0) @binding(5) var<storage, read_write> results: array<vec4f>;

// The two examples from the introduction of `filtering::gaussian`.

@compute @workgroup_size(8, 8)
fn horizontal(@builtin(global_invocation_id) id: vec3u) {
    if any(id.xy >= textureDimensions(src)) { return; }
    textureStore(dst, id.xy, gaussian_blur_x_2d(src, vec2i(id.xy), 0u, sigma));
}

fn blur_wrapped_x(src: texture_2d<f32>, p: vec2i, level: u32, sigma: f32) -> vec4f {
    let kernel = gaussian_kernel(sigma);
    var sum = vec4f(0.0);
    for (var i = -kernel.radius; i <= kernel.radius; i++) {
        let texel = load_wrapped_2d_f32(src, p + vec2i(i, 0), level);
        sum += gaussian_weight(kernel, i) * texel;
    }
    return sum;
}

@compute @workgroup_size(64)
fn wrapped_x_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = blur_wrapped_x(src, probe.xy, u32(probe.w), sigma);
}

@compute @workgroup_size(64)
fn x_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = gaussian_blur_x_2d(src, probe.xy, u32(probe.w), sigma);
}

@compute @workgroup_size(64)
fn y_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = gaussian_blur_y_2d(src, probe.xy, u32(probe.w), sigma);
}

@compute @workgroup_size(64)
fn x_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = gaussian_blur_x_3d(volume, probe.xyz, u32(probe.w), sigma);
}

@compute @workgroup_size(64)
fn y_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = gaussian_blur_y_3d(volume, probe.xyz, u32(probe.w), sigma);
}

@compute @workgroup_size(64)
fn z_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = gaussian_blur_z_3d(volume, probe.xyz, u32(probe.w), sigma);
}
