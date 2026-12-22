import nibe_gpu::geom::box::Box_2d_f32;
import nibe_gpu::sampling::depth_pyramid::{
    depth_pyramid_hidden_texture, depth_pyramid_hidden_texture_reversed,
    depth_pyramid_reduce_texture, depth_pyramid_reduce_texture_reversed,
};
import nibe_gpu::sampling::texel::mip_level_dims_2d;

struct Query {
    low: vec2f,
    high: vec2f,
    nearest: f32,
    nearest_reversed: f32,
}

@group(0) @binding(0) var standard: texture_2d<f32>;
@group(0) @binding(1) var reversed: texture_2d<f32>;
@group(0) @binding(2) var<storage, read> queries: array<Query>;
@group(0) @binding(3) var<storage, read_write> results: array<vec2u>;
@group(0) @binding(4) var destination: texture_storage_2d<r32float, write>;

// Builds one level of a reversed-Z pyramid from the level above it.
@compute @workgroup_size(8, 8)
fn build_reversed(@builtin(global_invocation_id) id: vec3u) {
    if any(id.xy >= textureDimensions(destination)) { return; }
    let depth = depth_pyramid_reduce_texture_reversed(reversed, id.xy, 0u);
    textureStore(destination, id.xy, vec4f(depth));
}

// Reduces every level of both chains but the last, reading through the view of
// the whole chain. Writes the results level after level, in rows.
@compute @workgroup_size(1)
fn reduce_levels() {
    let dims = textureDimensions(standard);
    var next = 0u;
    for (var level = 0u; level + 1u < textureNumLevels(standard); level++) {
        let size = mip_level_dims_2d(dims, level + 1u);
        for (var y = 0u; y < size.y; y++) {
            for (var x = 0u; x < size.x; x++) {
                let depth = depth_pyramid_reduce_texture(standard, vec2u(x, y), level);
                let depth_reversed = depth_pyramid_reduce_texture_reversed(reversed, vec2u(x, y), level);
                results[next] = vec2u(bitcast<u32>(depth), bitcast<u32>(depth_reversed));
                next++;
            }
        }
    }
}

@compute @workgroup_size(64)
fn test_queries(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&queries) { return; }
    let query = queries[id.x];
    let uv_box = Box_2d_f32(query.low, query.high);
    results[id.x] = vec2u(
        u32(depth_pyramid_hidden_texture(standard, uv_box, query.nearest)),
        u32(depth_pyramid_hidden_texture_reversed(reversed, uv_box, query.nearest_reversed)),
    );
}
