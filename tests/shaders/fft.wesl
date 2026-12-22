public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::{WorkgroupContext, require_power_of_two_workgroup};
import nibe_gpu::collectives::fft::{FFT_NO_INDEX, fft, fft_index, inverse_fft};
import nibe_gpu::math::complex::complex_mul_vec2f;

@group(0) @binding(0) var<storage, read> samples: array<vec2f>;
@group(0) @binding(1) var<storage, read> response: array<vec2f>;
@group(0) @binding(2) var<storage, read_write> output: array<vec2f>;
@group(0) @binding(3) var<uniform> points: vec4u;

// Filter one full block per workgroup as in the FFT module example.
@compute @workgroup_size(WORKGROUP_SIZE)
fn filter_blocks(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    require_power_of_two_workgroup();
    let points = 4u * WORKGROUP_SIZE;
    let first = id.x * points;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) {
        x[k] = samples[first + fft_index(k, points, ctx)];
    }
    x = fft(x, points, ctx);
    for (var k = 0u; k < 4u; k++) {
        x[k] = complex_mul_vec2f(x[k], response[fft_index(k, points, ctx)]);
    }
    x = inverse_fft(x, points, ctx);
    for (var k = 0u; k < 4u; k++) {
        output[first + fft_index(k, points, ctx)] = x[k];
    }
}

// Read the size from a uniform buffer. Leftover lanes skip the buffer
// accesses but still call the transform.
@compute @workgroup_size(WORKGROUP_SIZE)
fn small_transforms(ctx: WorkgroupContext) {
    var x: mat4x2f;
    let whole = fft_index(0u, points.x, ctx) != FFT_NO_INDEX;
    if whole {
        for (var k = 0u; k < 4u; k++) { x[k] = samples[fft_index(k, points.x, ctx)]; }
    }
    x = fft(x, points.x, ctx);
    if whole {
        for (var k = 0u; k < 4u; k++) { output[fft_index(k, points.x, ctx)] = x[k]; }
    }
}
