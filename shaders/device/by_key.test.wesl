// Generated from src/shaders/device/by_key.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::raw::scan::RawScanStep;
import nibe_gpu::device::runs::RunLengthStep;

import nibe_gpu::device::by_key::{reduce_by_key_f32, reduce_by_key_indexed_f32};

import nibe_gpu::device::by_key::{reduce_by_key_i32, reduce_by_key_indexed_i32};

import nibe_gpu::device::by_key::{reduce_by_key_indexed_u32, reduce_by_key_u32};

import nibe_gpu::device::by_key::ReduceByKeyStep;

@group(1) @binding(0)
var<storage, read> keys: array<u32>;
@group(1) @binding(1)
var<storage, read> order: array<u32>;
@group(1) @binding(2)
var<storage, read_write> data: array<u32>;
@group(1) @binding(3)
var<storage, read> values_u32: array<u32>;
@group(1) @binding(4)
var<storage, read> values_i32: array<i32>;
@group(1) @binding(5)
var<storage, read> values_f32: array<f32>;

fn direct_f32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_f32(s, 6u, &keys, &values_f32, &data, id, grid, ctx);
}

fn direct_f32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_f32(s, 6u, &keys, &values_f32, &data, id, grid, ctx);
}

fn direct_f32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_f32(s, 6u, &keys, &values_f32, &data, id, grid, ctx);
}

fn direct_f32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 1u);
    reduce_by_key_f32(s, 6u, &keys, &values_f32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(
    values_f32,
    array(0x40400000u, 0x40400000u, 0x41100000u, 0x40800000u, 0x40e00000u, 0x41100000u),
)
@buffer(data, 33u, 99u)
@expects(true)
@setup(direct_f32_1, 3, 2, 1)
@setup(direct_f32_0)
@setup(direct_f32_2, 3, 2, 1)
@setup(direct_f32_4, 3, 1, 1)
fn test_direct_f32(lane: u32) -> bool {
    return data[0] == 4u && data[12] == 6u && data[15] == 2u && data[16] == 5u && data[17] == 2u
        && data[18] == 5u && bitcast<f32>(data[21]) == 6 && bitcast<f32>(data[23]) == 9
        && bitcast<f32>(data[25]) == 4 && bitcast<f32>(data[27]) == 16 && data[28] == 0u
        && data[29] == 99u;
}

fn indexed_f32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_f32(s, 6u, &keys, &order, &values_f32, &data, id, grid, ctx);
}

fn indexed_f32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_f32(s, 6u, &keys, &order, &values_f32, &data, id, grid, ctx);
}

fn indexed_f32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_f32(s, 6u, &keys, &order, &values_f32, &data, id, grid, ctx);
}

fn indexed_f32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 1u);
    reduce_by_key_indexed_f32(s, 6u, &keys, &order, &values_f32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(
    values_f32,
    array(0x40400000u, 0x40400000u, 0x41100000u, 0x40800000u, 0x40e00000u, 0x41100000u),
)
@buffer(data, 33u, 99u)
@expects(true)
@setup(indexed_f32_1, 3, 2, 1)
@setup(indexed_f32_0)
@setup(indexed_f32_2, 3, 2, 1)
@setup(indexed_f32_4, 3, 1, 1)
fn test_indexed_f32(lane: u32) -> bool {
    return data[0] == 2u && data[8] == 0u && data[9] == 3u && data[10] == 6u && data[15] == 2u
        && data[16] == 5u && bitcast<f32>(data[21]) == 4 && data[22] == 3u
        && bitcast<f32>(data[23]) == 9 && data[24] == 2u && data[25] == 99u;
}

fn empty_f32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_f32(s, 0u, &keys, &values_f32, &data, id, grid, ctx);
}

fn empty_f32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_f32(s, 0u, &keys, &values_f32, &data, id, grid, ctx);
}

fn empty_f32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_f32(s, 0u, &keys, &values_f32, &data, id, grid, ctx);
}

fn empty_f32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 1u);
    reduce_by_key_f32(s, 0u, &keys, &values_f32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(
    values_f32,
    array(0x40400000u, 0x40400000u, 0x41100000u, 0x40800000u, 0x40e00000u, 0x41100000u),
)
@buffer(data, 33u, 99u)
@expects(true)
@setup(empty_f32_1, 3, 2, 1)
@setup(empty_f32_0)
@setup(empty_f32_2, 3, 2, 1)
@setup(empty_f32_4, 3, 1, 1)
fn test_empty_f32(lane: u32) -> bool {
    return data[0] == 0u && data[8] == 0u && data[21] == 99u;
}

fn direct_i32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_i32(s, 6u, &keys, &values_i32, &data, id, grid, ctx);
}

fn direct_i32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_i32(s, 6u, &keys, &values_i32, &data, id, grid, ctx);
}

fn direct_i32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_i32(s, 6u, &keys, &values_i32, &data, id, grid, ctx);
}

fn direct_i32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 1u);
    reduce_by_key_i32(s, 6u, &keys, &values_i32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(values_i32, array(3u, 3u, 9u, 4u, 7u, 9u))
@buffer(data, 33u, 99u)
@expects(true)
@setup(direct_i32_1, 3, 2, 1)
@setup(direct_i32_0)
@setup(direct_i32_2, 3, 2, 1)
@setup(direct_i32_4, 3, 1, 1)
fn test_direct_i32(lane: u32) -> bool {
    return data[0] == 4u && data[12] == 6u && data[15] == 2u && data[16] == 5u && data[17] == 2u
        && data[18] == 5u && bitcast<i32>(data[21]) == 6 && bitcast<i32>(data[23]) == 9
        && bitcast<i32>(data[25]) == 4 && bitcast<i32>(data[27]) == 16 && data[28] == 0u
        && data[29] == 99u;
}

fn indexed_i32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_i32(s, 6u, &keys, &order, &values_i32, &data, id, grid, ctx);
}

fn indexed_i32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_i32(s, 6u, &keys, &order, &values_i32, &data, id, grid, ctx);
}

fn indexed_i32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_i32(s, 6u, &keys, &order, &values_i32, &data, id, grid, ctx);
}

fn indexed_i32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 1u);
    reduce_by_key_indexed_i32(s, 6u, &keys, &order, &values_i32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(values_i32, array(3u, 3u, 9u, 4u, 7u, 9u))
@buffer(data, 33u, 99u)
@expects(true)
@setup(indexed_i32_1, 3, 2, 1)
@setup(indexed_i32_0)
@setup(indexed_i32_2, 3, 2, 1)
@setup(indexed_i32_4, 3, 1, 1)
fn test_indexed_i32(lane: u32) -> bool {
    return data[0] == 2u && data[8] == 0u && data[9] == 3u && data[10] == 6u && data[15] == 2u
        && data[16] == 5u && bitcast<i32>(data[21]) == 4 && data[22] == 3u
        && bitcast<i32>(data[23]) == 9 && data[24] == 2u && data[25] == 99u;
}

fn empty_i32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_i32(s, 0u, &keys, &values_i32, &data, id, grid, ctx);
}

fn empty_i32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_i32(s, 0u, &keys, &values_i32, &data, id, grid, ctx);
}

fn empty_i32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_i32(s, 0u, &keys, &values_i32, &data, id, grid, ctx);
}

fn empty_i32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 1u);
    reduce_by_key_i32(s, 0u, &keys, &values_i32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(values_i32, array(3u, 3u, 9u, 4u, 7u, 9u))
@buffer(data, 33u, 99u)
@expects(true)
@setup(empty_i32_1, 3, 2, 1)
@setup(empty_i32_0)
@setup(empty_i32_2, 3, 2, 1)
@setup(empty_i32_4, 3, 1, 1)
fn test_empty_i32(lane: u32) -> bool {
    return data[0] == 0u && data[8] == 0u && data[21] == 99u;
}

fn direct_u32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_u32(s, 6u, &keys, &values_u32, &data, id, grid, ctx);
}

fn direct_u32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_u32(s, 6u, &keys, &values_u32, &data, id, grid, ctx);
}

fn direct_u32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_u32(s, 6u, &keys, &values_u32, &data, id, grid, ctx);
}

fn direct_u32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 1u);
    reduce_by_key_u32(s, 6u, &keys, &values_u32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(values_u32, array(3u, 3u, 9u, 4u, 7u, 9u))
@buffer(data, 33u, 99u)
@expects(true)
@setup(direct_u32_1, 3, 2, 1)
@setup(direct_u32_0)
@setup(direct_u32_2, 3, 2, 1)
@setup(direct_u32_4, 3, 1, 1)
fn test_direct_u32(lane: u32) -> bool {
    return data[0] == 4u && data[12] == 6u && data[15] == 2u && data[16] == 5u && data[17] == 2u
        && data[18] == 5u && bitcast<u32>(data[21]) == 6 && bitcast<u32>(data[23]) == 9
        && bitcast<u32>(data[25]) == 4 && bitcast<u32>(data[27]) == 16 && data[28] == 0u
        && data[29] == 99u;
}

fn indexed_u32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_u32(s, 6u, &keys, &order, &values_u32, &data, id, grid, ctx);
}

fn indexed_u32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_u32(s, 6u, &keys, &order, &values_u32, &data, id, grid, ctx);
}

fn indexed_u32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 0u);
    reduce_by_key_indexed_u32(s, 6u, &keys, &order, &values_u32, &data, id, grid, ctx);
}

fn indexed_u32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 1u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 5u, 2u, 1u);
    reduce_by_key_indexed_u32(s, 6u, &keys, &order, &values_u32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(values_u32, array(3u, 3u, 9u, 4u, 7u, 9u))
@buffer(data, 33u, 99u)
@expects(true)
@setup(indexed_u32_1, 3, 2, 1)
@setup(indexed_u32_0)
@setup(indexed_u32_2, 3, 2, 1)
@setup(indexed_u32_4, 3, 1, 1)
fn test_indexed_u32(lane: u32) -> bool {
    return data[0] == 2u && data[8] == 0u && data[9] == 3u && data[10] == 6u && data[15] == 2u
        && data[16] == 5u && bitcast<u32>(data[21]) == 4 && data[22] == 3u
        && bitcast<u32>(data[23]) == 9 && data[24] == 2u && data[25] == 99u;
}

fn empty_u32_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 1u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_u32(s, 0u, &keys, &values_u32, &data, id, grid, ctx);
}

fn empty_u32_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 0u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_u32(s, 0u, &keys, &values_u32, &data, id, grid, ctx);
}

fn empty_u32_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 2u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 0u);
    reduce_by_key_u32(s, 0u, &keys, &values_u32, &data, id, grid, ctx);
}

fn empty_u32_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 1u, 0u, 4u, 8u, 15u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 21u, 0u, 2u, 1u);
    reduce_by_key_u32(s, 0u, &keys, &values_u32, &data, id, grid, ctx);
}

@buffer(keys, array(2u, 2u, 5u, 2u, 5u, 5u))
@buffer(order, array(3u, 1u, 0u, 5u, 4u, 2u))
@buffer(values_u32, array(3u, 3u, 9u, 4u, 7u, 9u))
@buffer(data, 33u, 99u)
@expects(true)
@setup(empty_u32_1, 3, 2, 1)
@setup(empty_u32_0)
@setup(empty_u32_2, 3, 2, 1)
@setup(empty_u32_4, 3, 1, 1)
fn test_empty_u32(lane: u32) -> bool {
    return data[0] == 0u && data[8] == 0u && data[21] == 99u;
}

// Only the second column changes. The sixth row is outside the live prefix.

fn composite_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 2u, 0u, 0u, 8u, 15u, 0u, 0u);

    var setup_runs = runs;
    setup_runs.phase = 1u;
    let s = ReduceByKeyStep(setup_runs, 0u, 0u, 0u, 0u);

    reduce_by_key_i32(s, 5u, &keys, &values_i32, &data, id, grid, ctx);
}

fn composite_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 2u, 0u, 0u, 8u, 15u, 0u, 0u);

    var setup_runs = runs;
    setup_runs.phase = 0u;
    let s = ReduceByKeyStep(setup_runs, 0u, 0u, 0u, 0u);

    reduce_by_key_i32(s, 5u, &keys, &values_i32, &data, id, grid, ctx);
}

fn composite_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 2u, 0u, 0u, 8u, 15u, 0u, 0u);

    var setup_runs = runs;
    setup_runs.phase = 2u;
    let s = ReduceByKeyStep(setup_runs, 0u, 0u, 0u, 0u);

    reduce_by_key_i32(s, 5u, &keys, &values_i32, &data, id, grid, ctx);
}

fn composite_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 2u, 0u, 0u, 8u, 15u, 0u, 0u);

    let s = ReduceByKeyStep(runs, 27u, 1u, 1u, 1u);

    reduce_by_key_i32(s, 5u, &keys, &values_i32, &data, id, grid, ctx);
}

fn composite_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 2u, 0u, 0u, 8u, 15u, 0u, 0u);

    let s = ReduceByKeyStep(runs, 27u, 2u, 1u, 1u);

    reduce_by_key_i32(s, 5u, &keys, &values_i32, &data, id, grid, ctx);
}

fn composite_5(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 2u, 0u, 0u, 8u, 15u, 0u, 0u);

    let s = ReduceByKeyStep(runs, 27u, 3u, 1u, 1u);

    reduce_by_key_i32(s, 5u, &keys, &values_i32, &data, id, grid, ctx);
}

fn composite_6(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let runs = RunLengthStep(RawScanStep(6u, 1u, 7u, 1u), 6u, 2u, 0u, 0u, 8u, 15u, 0u, 0u);

    let s = ReduceByKeyStep(runs, 27u, 4u, 1u, 1u);

    reduce_by_key_i32(s, 5u, &keys, &values_i32, &data, id, grid, ctx);
}

@buffer(keys, array(1u, 1u, 1u, 1u, 1u, 1u, 2u, 2u, 2u, 3u, 3u, 4u))
@buffer(values_i32, array(5u, 0xfffffffdu, 4u, 7u, 6u, 88u))
@buffer(data, 39u, 99u)
@expects(true)
@setup(composite_1, 3, 2, 1)
@setup(composite_0)
@setup(composite_2, 3, 2, 1)
@setup(composite_3)
fn test_composite_1(lane: u32) -> bool {
    return data[0] == 2u && data[10] == 5u && data[15] == 1u && data[16] == 1u && data[21] == 2u
        && data[22] == 3u && bitcast<i32>(data[27]) == -3i && data[28] == 0u && data[29] == 6u
        && data[30] == 0u && data[31] == 99u;
}

@buffer(keys, array(1u, 1u, 1u, 1u, 1u, 1u, 2u, 2u, 2u, 3u, 3u, 4u))
@buffer(values_i32, array(5u, 0xfffffffdu, 4u, 7u, 6u, 88u))
@buffer(data, 39u, 99u)
@expects(true)
@setup(composite_1, 3, 2, 1)
@setup(composite_0)
@setup(composite_2, 3, 2, 1)
@setup(composite_4)
fn test_composite_2(lane: u32) -> bool {
    return data[0] == 2u && data[10] == 5u && data[15] == 1u && data[16] == 1u && data[21] == 2u
        && data[22] == 3u && bitcast<i32>(data[27]) == 5i && data[28] == 0u && data[29] == 7u
        && data[30] == 0u && data[31] == 99u;
}

@buffer(keys, array(1u, 1u, 1u, 1u, 1u, 1u, 2u, 2u, 2u, 3u, 3u, 4u))
@buffer(values_i32, array(5u, 0xfffffffdu, 4u, 7u, 6u, 88u))
@buffer(data, 39u, 99u)
@expects(true)
@setup(composite_1, 3, 2, 1)
@setup(composite_0)
@setup(composite_2, 3, 2, 1)
@setup(composite_5)
fn test_composite_3(lane: u32) -> bool {
    return data[0] == 2u && data[10] == 5u && data[15] == 1u && data[16] == 1u && data[21] == 2u
        && data[22] == 3u && bitcast<i32>(data[27]) == -3i && data[28] == 5u && data[29] == 6u
        && data[30] == 7u && data[31] == 99u;
}

@buffer(keys, array(1u, 1u, 1u, 1u, 1u, 1u, 2u, 2u, 2u, 3u, 3u, 4u))
@buffer(values_i32, array(5u, 0xfffffffdu, 4u, 7u, 6u, 88u))
@buffer(data, 39u, 99u)
@expects(true)
@setup(composite_1, 3, 2, 1)
@setup(composite_0)
@setup(composite_2, 3, 2, 1)
@setup(composite_6)
fn test_composite_4(lane: u32) -> bool {
    return data[0] == 2u && data[10] == 5u && data[15] == 1u && data[16] == 1u && data[21] == 2u
        && data[22] == 3u && bitcast<i32>(data[27]) == -3i && data[28] == 1u && data[29] == 6u
        && data[30] == 4u && data[31] == 99u;
}

@group(1) @binding(6)
var<storage, read_write> indices: array<u32>;

fn reverse_order(ctx: WorkgroupContext) {
    for(var i = ctx.index; i < 2051u; i += WORKGROUP_SIZE) {
        indices[i] = 2050u - i;
    }
    if ctx.index == 0u {
        data[0] = 1u;
        data[2053] = 0u;
        data[2054] = 2051u;
    }
}

@buffer(keys, 2051u, 1u)
@buffer(values_u32, 2051u, 7u)
@buffer(indices, 2051u, 0u)
@buffer(data, 10258u, 99u)
@buffer_view(order, indices)
@expects(true)
@setup(reverse_order)
fn test_long_indexed_tie(ctx: WorkgroupContext) -> bool {
    let runs = RunLengthStep(RawScanStep(), 2051u, 1u, 1u, 0u, 2053u, 4105u, 0u, 0u);
    let s = ReduceByKeyStep(runs, 6156u, 4u, 1u, 1u);
    reduce_by_key_indexed_u32(s, 2051u, &keys, &order, &values_u32, &data, vec3u(), vec3u(1), ctx);
    storageBarrier();
    return data[6156] == 7u && data[6157] == 0u;
}
