import nibe_gpu::filtering::morphology::{
    erode_x_2d, erode_y_2d, erode_x_3d, erode_y_3d, erode_z_3d,
    dilate_x_2d, dilate_y_2d, dilate_x_3d, dilate_y_3d, dilate_z_3d,
};
import nibe_gpu::sampling::load::load_clamped_2d_f32;

// The bindings match `texture_gaussian.wesl`.
@group(0) @binding(0) var src: texture_2d<f32>;
@group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;

// The radius, or the shift of a widening pass, as a float to share the settings
// buffer of the other fixtures.
@group(0) @binding(2) var<uniform> radius: f32;
@group(0) @binding(3) var volume: texture_3d<f32>;

// Each probe packs texel coordinates into `xyz` and the mip level into `w`.
@group(0) @binding(4) var<storage, read> probes: array<vec4i>;

// One filtered texel per probe.
@group(0) @binding(5) var<storage, read_write> results: array<vec4f>;

// The two examples from the introduction of `filtering::morphology`.

@compute @workgroup_size(8, 8)
fn erode_horizontal(@builtin(global_invocation_id) id: vec3u) {
    if any(id.xy >= textureDimensions(src)) { return; }
    textureStore(dst, id.xy, erode_x_2d(src, vec2i(id.xy), 0u, 2u));
}

// Widens `dilated`, the output of `dilate_x_2d`, by `shift` texels.
fn widen_dilation_x(dilated: texture_2d<f32>, p: vec2i, shift: i32) -> vec4f {
    let before = load_clamped_2d_f32(dilated, p - vec2i(shift, 0), 0u);
    let after = load_clamped_2d_f32(dilated, p + vec2i(shift, 0), 0u);
    return max(before, after);
}

@compute @workgroup_size(64)
fn dilation_widen_x_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    results[id.x] = widen_dilation_x(src, probes[id.x].xy, i32(radius));
}

// The same for an erosion.
fn widen_erosion_x(eroded: texture_2d<f32>, p: vec2i, shift: i32) -> vec4f {
    let before = load_clamped_2d_f32(eroded, p - vec2i(shift, 0), 0u);
    let after = load_clamped_2d_f32(eroded, p + vec2i(shift, 0), 0u);
    return min(before, after);
}

@compute @workgroup_size(64)
fn erosion_widen_x_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    results[id.x] = widen_erosion_x(src, probes[id.x].xy, i32(radius));
}

@compute @workgroup_size(64)
fn erosion_x_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = erode_x_2d(src, probe.xy, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn erosion_y_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = erode_y_2d(src, probe.xy, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn erosion_x_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = erode_x_3d(volume, probe.xyz, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn erosion_y_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = erode_y_3d(volume, probe.xyz, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn erosion_z_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = erode_z_3d(volume, probe.xyz, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn dilation_x_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = dilate_x_2d(src, probe.xy, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn dilation_y_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = dilate_y_2d(src, probe.xy, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn dilation_x_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = dilate_x_3d(volume, probe.xyz, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn dilation_y_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = dilate_y_3d(volume, probe.xyz, u32(probe.w), u32(radius));
}

@compute @workgroup_size(64)
fn dilation_z_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = dilate_z_3d(volume, probe.xyz, u32(probe.w), u32(radius));
}
