import nibe_gpu::filtering::bilateral::{
    bilateral_filter_2d, bilateral_filter_3d,
    bilateral_range_weight_f32, bilateral_range_weight_vec3f,
};
import nibe_gpu::filtering::gaussian::{gaussian_kernel, gaussian_weight};
import nibe_gpu::sampling::load::load_clamped_2d_f32;

// The bindings match `texture_gaussian.wesl`, with two more textures.
@group(0) @binding(0) var src: texture_2d<f32>;
@group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;

// Holds `sigma` and `range_sigma`.
@group(0) @binding(2) var<uniform> widths: vec2f;
@group(0) @binding(3) var volume: texture_3d<f32>;

// Each probe packs texel coordinates into `xyz` and the mip level into `w`.
@group(0) @binding(4) var<storage, read> probes: array<vec4i>;

// One filtered texel per probe.
@group(0) @binding(5) var<storage, read_write> results: array<vec4f>;

// Unit normals and positions in `xyz`.
@group(0) @binding(6) var normal_guide: texture_2d<f32>;
@group(0) @binding(7) var position_guide: texture_2d<f32>;

// The two examples from the introduction of `filtering::bilateral`.

@compute @workgroup_size(8, 8)
fn denoise(@builtin(global_invocation_id) id: vec3u) {
    if any(id.xy >= textureDimensions(src)) { return; }
    textureStore(dst, id.xy, bilateral_filter_2d(src, vec2i(id.xy), 0u, 1.5, 0.1));
}

// Smooths `lighting` at texel `p`. `normals` holds unit normals and
// `positions` holds points in the same space.
fn smooth_lighting(
    lighting: texture_2d<f32>, normals: texture_2d<f32>, positions: texture_2d<f32>, p: vec2i,
) -> vec4f {
    let kernel = gaussian_kernel(1.0);
    let normal = load_clamped_2d_f32(normals, p, 0u).xyz;
    let position = load_clamped_2d_f32(positions, p, 0u).xyz;
    var sum = vec4f(0.0);
    var total = 0.0;
    for (var y = -kernel.radius; y <= kernel.radius; y++) {
        for (var x = -kernel.radius; x <= kernel.radius; x++) {
            let q = p + vec2i(x, y);
            let offset = load_clamped_2d_f32(positions, q, 0u).xyz - position;
            let weight = gaussian_weight(kernel, x) * gaussian_weight(kernel, y)
                * bilateral_range_weight_vec3f(load_clamped_2d_f32(normals, q, 0u).xyz, normal, 0.2)
                * bilateral_range_weight_f32(dot(normal, offset), 0.0, 0.05);
            sum += weight * load_clamped_2d_f32(lighting, q, 0u);
            total += weight;
        }
    }
    return sum / total;
}

@compute @workgroup_size(64)
fn guided_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    results[id.x] = smooth_lighting(src, normal_guide, position_guide, probes[id.x].xy);
}

@compute @workgroup_size(64)
fn filter_2d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = bilateral_filter_2d(src, probe.xy, u32(probe.w), widths.x, widths.y);
}

@compute @workgroup_size(64)
fn filter_3d(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&probes) { return; }
    let probe = probes[id.x];
    results[id.x] = bilateral_filter_3d(volume, probe.xyz, u32(probe.w), widths.x, widths.y);
}
