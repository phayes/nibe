import nibe_gpu::sampling::load::{
    load_linear_clamped_2d, load_linear_clamped_3d,
    load_linear_wrapped_2d, load_linear_wrapped_3d,
    load_linear_mirrored_2d, load_linear_mirrored_3d,
    load_linear_reflected_2d, load_linear_reflected_3d,
    load_linear_border_2d, load_linear_border_3d,
};

@group(0) @binding(0) var image: texture_2d<f32>;
@group(0) @binding(1) var volume: texture_3d<f32>;

// Each probe packs texel coordinates into `xyz` and the mip level into `w`.
@group(0) @binding(2) var<storage, read> probes: array<vec4f>;

// Store five values per probe in clamped, wrapped, mirrored, reflected and
// border order.
@group(0) @binding(3) var<storage, read_write> results: array<vec4f>;

// Match the first three boundary rules with hardware linear samplers.
@group(0) @binding(4) var clamp_sampler: sampler;
@group(0) @binding(5) var repeat_sampler: sampler;
@group(0) @binding(6) var mirror_sampler: sampler;

const border = vec4f(1000.0, -3.0, 17.0, 0.5);

// Record hardware results for clamping, wrapping and mirroring at each probe.
@compute @workgroup_size(64)
fn sample_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let level = probes[id.x].w;
    let uv = probes[id.x].xy / vec2f(textureDimensions(image, u32(level)));
    let first = 5u * id.x;
    results[first] = textureSampleLevel(image, clamp_sampler, uv, level);
    results[first + 1u] = textureSampleLevel(image, repeat_sampler, uv, level);
    results[first + 2u] = textureSampleLevel(image, mirror_sampler, uv, level);
}

@compute @workgroup_size(64)
fn sample_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let level = probes[id.x].w;
    let uvw = probes[id.x].xyz / vec3f(textureDimensions(volume, u32(level)));
    let first = 5u * id.x;
    results[first] = textureSampleLevel(volume, clamp_sampler, uvw, level);
    results[first + 1u] = textureSampleLevel(volume, repeat_sampler, uvw, level);
    results[first + 2u] = textureSampleLevel(volume, mirror_sampler, uvw, level);
}

@compute @workgroup_size(64)
fn load_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let texel = probes[id.x].xy;
    let level = u32(probes[id.x].w);
    let first = 5u * id.x;
    results[first] = load_linear_clamped_2d(image, texel, level);
    results[first + 1u] = load_linear_wrapped_2d(image, texel, level);
    results[first + 2u] = load_linear_mirrored_2d(image, texel, level);
    results[first + 3u] = load_linear_reflected_2d(image, texel, level);
    results[first + 4u] = load_linear_border_2d(image, texel, level, border);
}

@compute @workgroup_size(64)
fn load_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let texel = probes[id.x].xyz;
    let level = u32(probes[id.x].w);
    let first = 5u * id.x;
    results[first] = load_linear_clamped_3d(volume, texel, level);
    results[first + 1u] = load_linear_wrapped_3d(volume, texel, level);
    results[first + 2u] = load_linear_mirrored_3d(volume, texel, level);
    results[first + 3u] = load_linear_reflected_3d(volume, texel, level);
    results[first + 4u] = load_linear_border_3d(volume, texel, level, border);
}
