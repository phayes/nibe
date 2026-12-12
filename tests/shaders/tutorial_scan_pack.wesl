@group(0) @binding(0) var<storage, read> offsets: array<u32>;
@group(0) @binding(1) var<storage, read> total: u32;
@group(0) @binding(2) var<storage, read> vertices: array<vec4f>;
@group(0) @binding(3) var<storage, read_write> packed: array<vec4f>;

@compute @workgroup_size(64)
fn pack_vertices(@builtin(global_invocation_id) id: vec3u) {
    let cell = id.x;
    if cell >= arrayLength(&offsets) {
        return;
    }
    let start = offsets[cell];
    var end = total;
    if cell + 1u < arrayLength(&offsets) {
        end = offsets[cell + 1u];
    }
    for (var j = 0u; j < end - start; j++) {
        packed[start + j] = vertices[cell * 4u + j];
    }
}
