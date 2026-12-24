import nibe_gpu::transforms::quaternion::{quat_rotation_vector_between, quat_to_rotation_vector};

@group(0) @binding(0) var<storage, read> turns: array<vec4f, 3>;
@group(0) @binding(1) var<storage, read_write> largest_angle: f32;

// A starting orientation, then three orientations to turn to.
@group(0) @binding(2) var<storage, read> orientations: array<vec4f, 4>;

@compute @workgroup_size(1)
fn main() {
    var largest = 0.0;
    for (var i = 0u; i < 3u; i++) {
        largest = max(largest, length(quat_to_rotation_vector(turns[i])));
    }
    largest_angle = largest;
}

@compute @workgroup_size(1)
fn between() {
    var largest = 0.0;
    for (var i = 1u; i < 4u; i++) {
        largest = max(largest, length(quat_rotation_vector_between(orientations[0], orientations[i])));
    }
    largest_angle = largest;
}
