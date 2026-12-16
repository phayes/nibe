import nibe_gpu::sampling::load::{
    load_clamped_2d_i32, load_clamped_2d_u32,
    load_clamped_3d_i32, load_clamped_3d_u32,
    load_wrapped_2d_i32, load_mirrored_2d_i32,
    load_reflected_2d_i32, load_border_2d_i32,
    load_wrapped_2d_u32, load_mirrored_2d_u32,
    load_reflected_2d_u32, load_border_2d_u32,
    load_wrapped_2d_f32, load_mirrored_2d_f32,
    load_reflected_2d_f32, load_border_2d_f32,
    load_wrapped_3d_i32, load_mirrored_3d_i32,
    load_reflected_3d_i32, load_border_3d_i32,
    load_wrapped_3d_u32, load_mirrored_3d_u32,
    load_reflected_3d_u32, load_border_3d_u32,
    load_wrapped_3d_f32, load_mirrored_3d_f32,
    load_reflected_3d_f32, load_border_3d_f32,
};
import nibe_gpu::filtering::texture::{binomial7_x_3d_f32, binomial7_y_3d_f32, binomial7_z_3d_f32};

@group(0) @binding(0) var signed_image: texture_2d<i32>;
@group(0) @binding(1) var unsigned_image: texture_2d<u32>;
@group(0) @binding(2) var signed_volume: texture_3d<i32>;
@group(0) @binding(3) var unsigned_volume: texture_3d<u32>;
@group(0) @binding(4) var density: texture_3d<f32>;
@group(0) @binding(6) var image: texture_2d<f32>;
@group(0) @binding(5) var<storage, read_write> result: array<u32>;

@compute @workgroup_size(1)
fn main() {
    result[0] = bitcast<u32>(load_clamped_2d_i32(signed_image, vec2i(-1, 3), 0u).r);
    result[1] = load_clamped_2d_u32(unsigned_image, vec2i(9, -1), 0u).r;
    result[2] = bitcast<u32>(load_clamped_3d_i32(signed_volume, vec3i(1, 2, -3), 0u).r);
    result[3] = load_clamped_3d_u32(unsigned_volume, vec3i(-3, 1, 2), 0u).r;

    let p = vec3i(0, 1, 0);
    result[4] = bitcast<u32>(binomial7_x_3d_f32(density, p, 0u).r);
    result[5] = bitcast<u32>(binomial7_y_3d_f32(density, p, 0u).r);
    result[6] = bitcast<u32>(binomial7_z_3d_f32(density, p, 0u).r);
    let edge2 = vec2i(-1, 1);
    let edge3 = vec3i(-1, 1, 1);

    result[7] = bitcast<u32>(load_wrapped_2d_i32(signed_image, edge2, 0u).r);
    result[8] = bitcast<u32>(load_mirrored_2d_i32(signed_image, edge2, 0u).r);
    result[9] = bitcast<u32>(load_reflected_2d_i32(signed_image, edge2, 0u).r);
    result[10] = bitcast<u32>(load_border_2d_i32(signed_image, edge2, 0u, vec4i(77)).r);
    result[11] = bitcast<u32>(load_border_2d_i32(signed_image, vec2i(1), 0u, vec4i(77)).r);

    result[12] = bitcast<u32>(load_wrapped_2d_u32(unsigned_image, edge2, 0u).r);
    result[13] = bitcast<u32>(load_mirrored_2d_u32(unsigned_image, edge2, 0u).r);
    result[14] = bitcast<u32>(load_reflected_2d_u32(unsigned_image, edge2, 0u).r);
    result[15] = bitcast<u32>(load_border_2d_u32(unsigned_image, edge2, 0u, vec4u(77)).r);
    result[16] = bitcast<u32>(load_border_2d_u32(unsigned_image, vec2i(1), 0u, vec4u(77)).r);

    result[17] = bitcast<u32>(load_wrapped_2d_f32(image, edge2, 0u).r);
    result[18] = bitcast<u32>(load_mirrored_2d_f32(image, edge2, 0u).r);
    result[19] = bitcast<u32>(load_reflected_2d_f32(image, edge2, 0u).r);
    result[20] = bitcast<u32>(load_border_2d_f32(image, edge2, 0u, vec4f(77)).r);
    result[21] = bitcast<u32>(load_border_2d_f32(image, vec2i(1), 0u, vec4f(77)).r);

    result[22] = bitcast<u32>(load_wrapped_3d_i32(signed_volume, edge3, 0u).r);
    result[23] = bitcast<u32>(load_mirrored_3d_i32(signed_volume, edge3, 0u).r);
    result[24] = bitcast<u32>(load_reflected_3d_i32(signed_volume, edge3, 0u).r);
    result[25] = bitcast<u32>(load_border_3d_i32(signed_volume, edge3, 0u, vec4i(77)).r);
    result[26] = bitcast<u32>(load_border_3d_i32(signed_volume, vec3i(1), 0u, vec4i(77)).r);

    result[27] = bitcast<u32>(load_wrapped_3d_u32(unsigned_volume, edge3, 0u).r);
    result[28] = bitcast<u32>(load_mirrored_3d_u32(unsigned_volume, edge3, 0u).r);
    result[29] = bitcast<u32>(load_reflected_3d_u32(unsigned_volume, edge3, 0u).r);
    result[30] = bitcast<u32>(load_border_3d_u32(unsigned_volume, edge3, 0u, vec4u(77)).r);
    result[31] = bitcast<u32>(load_border_3d_u32(unsigned_volume, vec3i(1), 0u, vec4u(77)).r);

    result[32] = bitcast<u32>(load_wrapped_3d_f32(density, edge3, 0u).r);
    result[33] = bitcast<u32>(load_mirrored_3d_f32(density, edge3, 0u).r);
    result[34] = bitcast<u32>(load_reflected_3d_f32(density, edge3, 0u).r);
    result[35] = bitcast<u32>(load_border_3d_f32(density, edge3, 0u, vec4f(77)).r);
    result[36] = bitcast<u32>(load_border_3d_f32(density, vec3i(1), 0u, vec4f(77)).r);
}
