import nibe_gpu::transforms::quaternion::quat_to_rotation_vector;

@group(0) @binding(0) var<storage, read> turns: array<vec4f, 3>;
@group(0) @binding(1) var<storage, read_write> largest_angle: f32;

@compute @workgroup_size(1)
fn main() {
    var largest = 0.0;
    for (var i = 0u; i < 3u; i++) {
        largest = max(largest, length(quat_to_rotation_vector(turns[i])));
    }
    largest_angle = largest;
}
