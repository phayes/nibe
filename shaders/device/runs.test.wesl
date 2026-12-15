// Generated from src/shaders/device/runs.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::runs::{RunLengthStep, run_length_encode, run_length_encode_indexed};
import nibe_gpu::device::raw::scan::RawScanStep;

@group(1) @binding(0)
var<storage, read> keys: array<u32>;
@group(1) @binding(1)
var<storage, read> order: array<u32>;
@group(1) @binding(2)
var<storage, read_write> data: array<u32>;

fn indexed_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 8u, 2u, 1u, 1u, 10u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 7u, &keys, &order, &data, id, grid, ctx);
}

fn indexed_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(8u, 1u, 9u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    run_length_encode_indexed(s, 7u, &keys, &order, &data, id, grid, ctx);
}

fn indexed_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 8u, 2u, 1u, 2u, 10u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 7u, &keys, &order, &data, id, grid, ctx);
}

fn indexed_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 8u, 2u, 1u, 3u, 10u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 7u, &keys, &order, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 5u, 2u, 2u, 2u, 2u, 3u, 4u, 1u, 1u, 4u, 3u, 3u, 4u))
@buffer(order, array(0u, 5u, 6u, 1u, 4u, 2u, 3u, 0xffffffffu))
@buffer(data, 44u, 0xdeadbeefu)
@expects(true)
@setup(indexed_1, 2, 2, 2)
@setup(indexed_0)
@setup(indexed_2, 2, 2, 2)
@setup(indexed_3, 2, 2, 2)
fn test_indexed_runs(lane: u32) -> bool {
    if data[0] != 3u || data[14] != 0xdeadbeefu || data[38] != 0xdeadbeefu {
        return false;
    }

    let ids = array(0u, 0u, 0u, 1u, 1u, 2u, 2u);
    let offsets = vec4u(0, 3, 5, 7);
    let lengths = vec3u(3, 2, 2);
    let values = vec3u(2, 2, 5);
    if any(vec3u(data[27], data[28], data[29]) != vec3u(3, 4, 1)) {
        return false;
    }

    for(var i = 0u; i < 7u; i++) {
        if data[1u + i] != ids[i] {
            return false;
        }
    }
    return all(vec4u(data[10], data[11], data[12], data[13]) == offsets)
        && all(vec3u(data[19], data[20], data[21]) == values)
        && all(vec3u(data[35], data[36], data[37]) == lengths);
}

fn direct_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 8u, 1u, 0u, 1u, 10u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

fn direct_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(8u, 1u, 9u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

fn direct_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 8u, 1u, 0u, 2u, 10u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

fn direct_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 8u, 1u, 0u, 3u, 10u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 5u, 2u, 2u, 2u, 2u, 3u, 4u, 1u, 1u, 4u, 3u, 3u, 4u))
@buffer(order, array(0u, 5u, 6u, 1u, 4u, 2u, 3u, 0xffffffffu))
@buffer(data, 44u, 0xdeadbeefu)
@expects(true)
@setup(direct_1, 2, 2, 2)
@setup(direct_0)
@setup(direct_2, 2, 2, 2)
@setup(direct_3, 2, 2, 2)
fn test_direct_runs(lane: u32) -> bool {
    if data[0] != 3u || data[14] != 0xdeadbeefu || data[38] != 0xdeadbeefu {
        return false;
    }

    let ids = array(0u, 0u, 1u, 1u, 2u, 2u, 2u, 2u);
    let offsets = vec4u(0, 2, 4, 8);
    let lengths = vec3u(2, 2, 4);
    let values = vec3u(2, 5, 2);

    for(var i = 0u; i < 8u; i++) {
        if data[1u + i] != ids[i] {
            return false;
        }
    }
    return all(vec4u(data[10], data[11], data[12], data[13]) == offsets)
        && all(vec3u(data[19], data[20], data[21]) == values)
        && all(vec3u(data[35], data[36], data[37]) == lengths);
}

fn empty_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 0u, 1u, 0u, 1u, 2u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

fn empty_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(0u, 1u, 1u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

fn empty_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 0u, 1u, 0u, 2u, 2u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

fn empty_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = RunLengthStep(RawScanStep(), 0u, 1u, 0u, 3u, 2u, 19u, 35u, 1u);

    run_length_encode_indexed(s, 8u, &keys, &order, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 5u, 2u, 2u, 2u, 2u, 3u, 4u, 1u, 1u, 4u, 3u, 3u, 4u))
@buffer(order, array(0u, 5u, 6u, 1u, 4u, 2u, 3u, 0xffffffffu))
@buffer(data, 44u, 0xdeadbeefu)
@expects(true)
@setup(empty_1, 2, 2, 2)
@setup(empty_0)
@setup(empty_2, 2, 2, 2)
@setup(empty_3, 2, 2, 2)
fn test_empty_runs(lane: u32) -> bool {
    return data[0] == 0u && data[2] == 0u && data[3] == 0xdeadbeefu;
}

// A second run starts in the second raw scan block. Hide the final key.
@group(1) @binding(3)
var<storage, read_write> input_rows: array<u32>;
fn seed(lane: u32) {
    if lane == 0u {
        input_rows[8u * WORKGROUP_SIZE] = 55u;
    }
}

fn long_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 2u;

    let s = RunLengthStep(RawScanStep(), n, 1u, 0u, 1u, n + 4u, 2u * n + 5u, 0u, 0u);

    run_length_encode(s, n - 1u, &keys, &data, id, grid, ctx);
}

fn long_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 2u;

    let raw = RawScanStep(n, 1u, n + 2u, 0u);

    let s = RunLengthStep(raw, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    run_length_encode(s, n - 1u, &keys, &data, id, grid, ctx);
}

fn long_5(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 2u;

    let raw = RawScanStep(2u, n + 2u, n + 1u, 5u);

    let s = RunLengthStep(raw, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    run_length_encode(s, n - 1u, &keys, &data, id, grid, ctx);
}

fn long_6(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 2u;

    let raw = RawScanStep(n, 1u, n + 2u, 2u);

    let s = RunLengthStep(raw, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    run_length_encode(s, n - 1u, &keys, &data, id, grid, ctx);
}

fn long_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 2u;

    let s = RunLengthStep(RawScanStep(), n, 1u, 0u, 2u, n + 4u, 2u * n + 5u, 0u, 0u);

    run_length_encode(s, n - 1u, &keys, &data, id, grid, ctx);
}

@buffer(input_rows, 8194u, 42u)
@buffer(data, 24588u, 99u)
@buffer_view(keys, input_rows)
@expects(true)
@setup(seed)
@setup(long_1, 10, 1, 1)
@setup(long_4, 2, 1, 1)
@setup(long_5)
@setup(long_6, 2, 1, 1)
@setup(long_2, 10, 1, 1)
fn test_unique_long_run(lane: u32) -> bool {
    let n = 8u * WORKGROUP_SIZE + 2u;
    return data[0] == 2u && data[n + 4u] == 0u && data[n + 5u] == n - 2u && data[n + 6u] == n - 1u
        && data[2u * n + 5u] == 42u && data[2u * n + 6u] == 55u && data[2u * n + 7u] == 99u;
}
