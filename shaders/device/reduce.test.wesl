// Generated from src/shaders/device/reduce.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::reduce::{ReduceStep, reduce_f32, reduce_i32, reduce_u32};

@group(1) @binding(0)
var<storage, read_write> source: array<u32>;
@group(1) @binding(1)
var<storage, read_write> data: array<u32>;

@group(1) @binding(2)
var<storage, read> input_f32: array<f32>;

@group(1) @binding(3)
var<storage, read> input_i32: array<i32>;

@group(1) @binding(4)
var<storage, read> input_u32: array<u32>;

fn init_f32(lane: u32) {
    if lane == 0u {
        let end = 8u * WORKGROUP_SIZE;
        source[1] = bitcast<u32>(-2.0);
        source[3] = bitcast<u32>(9.0);
        source[end] = bitcast<u32>(9.0);
        source[end + 1u] = bitcast<u32>(-2.0);
    }
}

fn p0_0_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 0u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

fn p0_1_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 0u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 0x40000000u)
@buffer(data, 8u, 99u)
@buffer_view(input_f32, source)
@expects(true)
@setup(init_f32)
@setup(p0_0_f32, 2, 2, 1)
@setup(p0_1_f32)
fn test_f32_0(lane: u32) -> bool {
    let expected = f32(16u * WORKGROUP_SIZE + 10u);

    return bitcast<f32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p1_0_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 1u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

fn p1_1_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 1u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 0x40000000u)
@buffer(data, 8u, 99u)
@buffer_view(input_f32, source)
@expects(true)
@setup(init_f32)
@setup(p1_0_f32, 2, 2, 1)
@setup(p1_1_f32)
fn test_f32_1(lane: u32) -> bool {
    let expected = -2.0;

    return bitcast<f32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p2_0_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 2u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

fn p2_1_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 2u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 0x40000000u)
@buffer(data, 8u, 99u)
@buffer_view(input_f32, source)
@expects(true)
@setup(init_f32)
@setup(p2_0_f32, 2, 2, 1)
@setup(p2_1_f32)
fn test_f32_2(lane: u32) -> bool {
    let expected = 9.0;

    return bitcast<f32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p3_0_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 3u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

fn p3_1_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 3u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 0x40000000u)
@buffer(data, 8u, 99u)
@buffer_view(input_f32, source)
@expects(true)
@setup(init_f32)
@setup(p3_0_f32, 2, 2, 1)
@setup(p3_1_f32)
fn test_f32_3(lane: u32) -> bool {
    let expected = -2.0;

    return bitcast<f32>(data[0]) == expected && data[1] == bitcast<u32>(9.0) && data[6] == 99u;
}

fn p4_0_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 4u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

fn p4_1_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 4u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 0x40000000u)
@buffer(data, 8u, 99u)
@buffer_view(input_f32, source)
@expects(true)
@setup(init_f32)
@setup(p4_0_f32, 2, 2, 1)
@setup(p4_1_f32)
fn test_f32_4(lane: u32) -> bool {
    let expected = -2.0;

    return bitcast<f32>(data[0]) == expected && data[1] == 1u && data[6] == 99u;
}

fn p5_0_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 5u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

fn p5_1_f32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 5u);
    reduce_f32(step, &input_f32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 0x40000000u)
@buffer(data, 8u, 99u)
@buffer_view(input_f32, source)
@expects(true)
@setup(init_f32)
@setup(p5_0_f32, 2, 2, 1)
@setup(p5_1_f32)
fn test_f32_5(lane: u32) -> bool {
    let expected = 9.0;

    return bitcast<f32>(data[0]) == expected && data[1] == 3u && data[6] == 99u;
}

fn init_i32(lane: u32) {
    if lane == 0u {
        let end = 8u * WORKGROUP_SIZE;
        source[1] = bitcast<u32>(-2i);
        source[3] = bitcast<u32>(9i);
        source[end] = bitcast<u32>(9i);
        source[end + 1u] = bitcast<u32>(-2i);
    }
}

fn p0_0_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 0u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

fn p0_1_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 0u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_i32, source)
@expects(true)
@setup(init_i32)
@setup(p0_0_i32, 2, 2, 1)
@setup(p0_1_i32)
fn test_i32_0(lane: u32) -> bool {
    let expected = i32(16u * WORKGROUP_SIZE + 10u);

    return bitcast<i32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p1_0_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 1u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

fn p1_1_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 1u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_i32, source)
@expects(true)
@setup(init_i32)
@setup(p1_0_i32, 2, 2, 1)
@setup(p1_1_i32)
fn test_i32_1(lane: u32) -> bool {
    let expected = -2i;

    return bitcast<i32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p2_0_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 2u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

fn p2_1_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 2u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_i32, source)
@expects(true)
@setup(init_i32)
@setup(p2_0_i32, 2, 2, 1)
@setup(p2_1_i32)
fn test_i32_2(lane: u32) -> bool {
    let expected = 9i;

    return bitcast<i32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p3_0_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 3u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

fn p3_1_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 3u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_i32, source)
@expects(true)
@setup(init_i32)
@setup(p3_0_i32, 2, 2, 1)
@setup(p3_1_i32)
fn test_i32_3(lane: u32) -> bool {
    let expected = -2i;

    return bitcast<i32>(data[0]) == expected && data[1] == bitcast<u32>(9i) && data[6] == 99u;
}

fn p4_0_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 4u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

fn p4_1_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 4u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_i32, source)
@expects(true)
@setup(init_i32)
@setup(p4_0_i32, 2, 2, 1)
@setup(p4_1_i32)
fn test_i32_4(lane: u32) -> bool {
    let expected = -2i;

    return bitcast<i32>(data[0]) == expected && data[1] == 1u && data[6] == 99u;
}

fn p5_0_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 5u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

fn p5_1_i32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 5u);
    reduce_i32(step, &input_i32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_i32, source)
@expects(true)
@setup(init_i32)
@setup(p5_0_i32, 2, 2, 1)
@setup(p5_1_i32)
fn test_i32_5(lane: u32) -> bool {
    let expected = 9i;

    return bitcast<i32>(data[0]) == expected && data[1] == 3u && data[6] == 99u;
}

fn init_u32(lane: u32) {
    if lane == 0u {
        let end = 8u * WORKGROUP_SIZE;
        source[1] = bitcast<u32>(1u);
        source[3] = bitcast<u32>(9u);
        source[end] = bitcast<u32>(9u);
        source[end + 1u] = bitcast<u32>(1u);
    }
}

fn p0_0_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 0u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

fn p0_1_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 0u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_u32, source)
@expects(true)
@setup(init_u32)
@setup(p0_0_u32, 2, 2, 1)
@setup(p0_1_u32)
fn test_u32_0(lane: u32) -> bool {
    let expected = u32(16u * WORKGROUP_SIZE + 16u);

    return bitcast<u32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p1_0_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 1u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

fn p1_1_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 1u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_u32, source)
@expects(true)
@setup(init_u32)
@setup(p1_0_u32, 2, 2, 1)
@setup(p1_1_u32)
fn test_u32_1(lane: u32) -> bool {
    let expected = 1u;

    return bitcast<u32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p2_0_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 2u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

fn p2_1_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 2u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_u32, source)
@expects(true)
@setup(init_u32)
@setup(p2_0_u32, 2, 2, 1)
@setup(p2_1_u32)
fn test_u32_2(lane: u32) -> bool {
    let expected = 9u;

    return bitcast<u32>(data[0]) == expected && data[1] == 0u && data[6] == 99u;
}

fn p3_0_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 3u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

fn p3_1_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 3u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_u32, source)
@expects(true)
@setup(init_u32)
@setup(p3_0_u32, 2, 2, 1)
@setup(p3_1_u32)
fn test_u32_3(lane: u32) -> bool {
    let expected = 1u;

    return bitcast<u32>(data[0]) == expected && data[1] == bitcast<u32>(9u) && data[6] == 99u;
}

fn p4_0_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 4u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

fn p4_1_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 4u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_u32, source)
@expects(true)
@setup(init_u32)
@setup(p4_0_u32, 2, 2, 1)
@setup(p4_1_u32)
fn test_u32_4(lane: u32) -> bool {
    let expected = 1u;

    return bitcast<u32>(data[0]) == expected && data[1] == 1u && data[6] == 99u;
}

fn p5_0_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(8u * WORKGROUP_SIZE + 2u, 0u, 2u, 5u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

fn p5_1_u32(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ReduceStep(2u, 2u, 0u, 5u);
    reduce_u32(step, &input_u32, &data, id, grid, ctx);
}

@buffer(source, 8194u, 2u)
@buffer(data, 8u, 99u)
@buffer_view(input_u32, source)
@expects(true)
@setup(init_u32)
@setup(p5_0_u32, 2, 2, 1)
@setup(p5_1_u32)
fn test_u32_5(lane: u32) -> bool {
    let expected = 9u;

    return bitcast<u32>(data[0]) == expected && data[1] == 3u && data[6] == 99u;
}

@buffer(input_u32, 1u, 4u)
@buffer(data, 2u, 99u)
@expects(true)
fn test_empty(ctx: WorkgroupContext) -> bool {
    reduce_u32(ReduceStep(0u, 0u, 0u, 4u), &input_u32, &data, vec3u(), vec3u(1), ctx);
    storageBarrier();
    return data[0] == 0xffffffffu && data[1] == 0xffffffffu;
}

@buffer(input_u32, array(0xffffffffu, 2u))
@buffer(data, 2u, 99u)
@expects(true)
fn test_wrapping_sum(ctx: WorkgroupContext) -> bool {
    reduce_u32(ReduceStep(2u, 0u, 0u, 0u), &input_u32, &data, vec3u(), vec3u(1), ctx);
    storageBarrier();
    return data[0] == 1u && data[1] == 0u;
}

@buffer(input_u32, 5u, 0xffffffffu)
@buffer(data, 2u, 99u)
@expects(true)
fn test_identity_tie(ctx: WorkgroupContext) -> bool {
    reduce_u32(ReduceStep(5u, 0u, 0u, 4u), &input_u32, &data, vec3u(), vec3u(1), ctx);
    storageBarrier();
    return data[0] == 0xffffffffu && data[1] == 0u;
}

@buffer(input_f32, 1u, 0u)
@buffer(data, 2u, 99u)
@expects(true)
fn test_empty_float_bounds(ctx: WorkgroupContext) -> bool {
    reduce_f32(ReduceStep(0u, 0u, 0u, 3u), &input_f32, &data, vec3u(), vec3u(1), ctx);
    storageBarrier();
    return data[0] == 0x7f7fffffu && data[1] == 0xff7fffffu;
}

fn tie_seed(lane: u32) {
    if lane == 0u {
        source[1] = 1u;
        source[WORKGROUP_SIZE] = 1u;
    }
}

@buffer(source, 1025u, 9u)
@buffer(data, 2u, 99u)
@buffer_view(input_u32, source)
@expects(true)
@setup(tie_seed)
fn test_tie_by_index(ctx: WorkgroupContext) -> bool {
    reduce_u32(
        ReduceStep(WORKGROUP_SIZE + 1u, 0u, 0u, 4u),
        &input_u32,
        &data,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return data[0] == 1u && data[1] == 1u;
}
