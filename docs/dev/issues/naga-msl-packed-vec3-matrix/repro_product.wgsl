struct Body {
    inverse_inertia: vec3f,
    inverse_mass: f32,
}

@group(0) @binding(0) var<storage, read_write> data: array<vec4f, 4>;

fn turn(m: mat3x3f, body: Body, v: vec3f) -> vec3f {
    return m * (body.inverse_inertia * v);
}

@compute @workgroup_size(1)
fn main() {
    let m = mat3x3f(data[0].xyz, data[1].xyz, data[2].xyz);
    let body = Body(data[3].xyz, data[3].w);
    data[0] = vec4f(turn(m, body, data[1].xyz), 1.0);
}
