import nibe_gpu::filtering::texture::{binomial7_x_2d_f32, binomial7_y_2d_f32};

@group(0) @binding(0) var src: texture_2d<f32>;
@group(0) @binding(1) var temp: texture_storage_2d<rgba16float, write>;
@group(0) @binding(2) var<storage, read_write> pixels: array<vec4f>;

@compute @workgroup_size(8, 8)
fn horizontal(@builtin(global_invocation_id) id: vec3u) {
    if any(id.xy >= textureDimensions(src, 1u)) { return; }
    textureStore(temp, id.xy, binomial7_x_2d_f32(src, vec2i(id.xy), 1u));
}

@compute @workgroup_size(8, 8)
fn vertical(@builtin(global_invocation_id) id: vec3u) {
    let dims = textureDimensions(src);
    if any(id.xy >= dims) { return; }
    pixels[id.y * dims.x + id.x] = binomial7_y_2d_f32(src, vec2i(id.xy), 0u);
}
