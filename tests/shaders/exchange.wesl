public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::exchange::{
    load_striped_vec4f, striped_to_blocked_vec4f, store_blocked_vec4f,
};

@group(0) @binding(0) var<storage, read> samples: array<f32>;
@group(0) @binding(1) var<storage, read_write> output: array<f32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn differences(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let width = 4u * WORKGROUP_SIZE;
    let first = id.x * width;
    let s = load_striped_vec4f(&samples, first, width, 0.0, ctx);
    let b = striped_to_blocked_vec4f(s, ctx);
    let result = vec4f(b.x, b.y - b.x, b.z, b.w - b.z);
    store_blocked_vec4f(&output, first, width, result, ctx);
}
