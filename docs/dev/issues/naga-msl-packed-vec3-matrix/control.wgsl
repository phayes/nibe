struct Sphere {
    centre: vec3f,
    radius: f32,
}

@group(0) @binding(0) var<storage, read_write> data: array<vec4f, 4>;

fn transform(m: mat3x3f, sphere: Sphere, direction: vec3f) -> vec3f {
    let point = sphere.centre + sphere.radius * direction;
    return m * point;
}

@compute @workgroup_size(1)
fn main() {
    let m = mat3x3f(data[0].xyz, data[1].xyz, data[2].xyz);
    let sphere = Sphere(data[3].xyz, data[3].w);
    data[0] = vec4f(transform(m, sphere, data[1].xyz), 1.0);
}
