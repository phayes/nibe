import nibe_gpu::sampling::cubic::{
    sample_catmull_rom_2d, sample_catmull_rom_3d,
    sample_cubic_bspline_2d, sample_cubic_bspline_3d,
};

// The bindings and output layout match `texture_load_linear.wesl`.
@group(0) @binding(0) var image: texture_2d<f32>;
@group(0) @binding(1) var volume: texture_3d<f32>;

// Each probe packs texel coordinates into `xyz` and the mip level into `w`.
@group(0) @binding(2) var<storage, read> probes: array<vec4f>;

// Reserve five values per probe. The first three hold the results for the
// clamp, repeat and mirror samplers. The last two are not written.
@group(0) @binding(3) var<storage, read_write> results: array<vec4f>;

@group(0) @binding(4) var clamp_sampler: sampler;
@group(0) @binding(5) var repeat_sampler: sampler;
@group(0) @binding(6) var mirror_sampler: sampler;

@compute @workgroup_size(64)
fn bspline_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let level = u32(probes[id.x].w);
    let uv = probes[id.x].xy / vec2f(textureDimensions(image, level));
    let first = 5u * id.x;
    results[first] = sample_cubic_bspline_2d(image, clamp_sampler, uv, level);
    results[first + 1u] = sample_cubic_bspline_2d(image, repeat_sampler, uv, level);
    results[first + 2u] = sample_cubic_bspline_2d(image, mirror_sampler, uv, level);
}

@compute @workgroup_size(64)
fn bspline_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let level = u32(probes[id.x].w);
    let uvw = probes[id.x].xyz / vec3f(textureDimensions(volume, level));
    let first = 5u * id.x;
    results[first] = sample_cubic_bspline_3d(volume, clamp_sampler, uvw, level);
    results[first + 1u] = sample_cubic_bspline_3d(volume, repeat_sampler, uvw, level);
    results[first + 2u] = sample_cubic_bspline_3d(volume, mirror_sampler, uvw, level);
}

@compute @workgroup_size(64)
fn catmull_rom_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let level = u32(probes[id.x].w);
    let uv = probes[id.x].xy / vec2f(textureDimensions(image, level));
    let first = 5u * id.x;
    results[first] = sample_catmull_rom_2d(image, clamp_sampler, uv, level);
    results[first + 1u] = sample_catmull_rom_2d(image, repeat_sampler, uv, level);
    results[first + 2u] = sample_catmull_rom_2d(image, mirror_sampler, uv, level);
}

@compute @workgroup_size(64)
fn catmull_rom_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let level = u32(probes[id.x].w);
    let uvw = probes[id.x].xyz / vec3f(textureDimensions(volume, level));
    let first = 5u * id.x;
    results[first] = sample_catmull_rom_3d(volume, clamp_sampler, uvw, level);
    results[first + 1u] = sample_catmull_rom_3d(volume, repeat_sampler, uvw, level);
    results[first + 2u] = sample_catmull_rom_3d(volume, mirror_sampler, uvw, level);
}
