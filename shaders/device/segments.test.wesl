// Generated from src/shaders/device/segments.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::segments::{
    SegmentStep,
    segmented_reduce_f32,
    segmented_reduce_i32,
    segmented_reduce_u32,
    segmented_scan_f32,
    segmented_scan_i32,
    segmented_scan_u32
};
@group(1) @binding(0)
var<storage, read> offsets: array<u32>;
@group(1) @binding(1)
var<storage, read_write> data: array<u32>;
@group(1) @binding(2)
var<storage, read> nums: array<u32>;
@group(1) @binding(3)
var<storage, read> floats: array<f32>;
@group(1) @binding(4)
var<storage, read> signed_values: array<i32>;

fn row_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_reduce_u32(SegmentStep(11u, 3u, 1u, 0u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(99u, 1u, 4u, 4u, 10u))
@buffer(nums, array(90u, 7u, 2u, 7u, 9u, 5u, 1u, 3u, 1u, 8u, 55u))
@buffer(data, 7u, 77u)
@expects(true)
@setup(row_0, 2, 2, 1)
fn test_rows_0(lane: u32) -> bool {
    let expected = array(16u, 0u, 0u, 0u, 27u, 0u, 77u);
    for(var i = 0u; i < 7u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn row_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_reduce_u32(SegmentStep(11u, 3u, 1u, 1u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(99u, 1u, 4u, 4u, 10u))
@buffer(nums, array(90u, 7u, 2u, 7u, 9u, 5u, 1u, 3u, 1u, 8u, 55u))
@buffer(data, 7u, 77u)
@expects(true)
@setup(row_1, 2, 2, 1)
fn test_rows_1(lane: u32) -> bool {
    let expected = array(2u, 0u, 0xffffffffu, 0u, 1u, 0u, 77u);
    for(var i = 0u; i < 7u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn row_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_reduce_u32(SegmentStep(11u, 3u, 1u, 2u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(99u, 1u, 4u, 4u, 10u))
@buffer(nums, array(90u, 7u, 2u, 7u, 9u, 5u, 1u, 3u, 1u, 8u, 55u))
@buffer(data, 7u, 77u)
@expects(true)
@setup(row_2, 2, 2, 1)
fn test_rows_2(lane: u32) -> bool {
    let expected = array(7u, 0u, 0u, 0u, 9u, 0u, 77u);
    for(var i = 0u; i < 7u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn row_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_reduce_u32(SegmentStep(11u, 3u, 1u, 3u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(99u, 1u, 4u, 4u, 10u))
@buffer(nums, array(90u, 7u, 2u, 7u, 9u, 5u, 1u, 3u, 1u, 8u, 55u))
@buffer(data, 7u, 77u)
@expects(true)
@setup(row_3, 2, 2, 1)
fn test_rows_3(lane: u32) -> bool {
    let expected = array(2u, 7u, 0xffffffffu, 0u, 1u, 9u, 77u);
    for(var i = 0u; i < 7u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn row_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_reduce_u32(SegmentStep(11u, 3u, 1u, 4u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(99u, 1u, 4u, 4u, 10u))
@buffer(nums, array(90u, 7u, 2u, 7u, 9u, 5u, 1u, 3u, 1u, 8u, 55u))
@buffer(data, 7u, 77u)
@expects(true)
@setup(row_4, 2, 2, 1)
fn test_rows_4(lane: u32) -> bool {
    let expected = array(2u, 2u, 0xffffffffu, 0xffffffffu, 1u, 6u, 77u);
    for(var i = 0u; i < 7u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn row_5(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_reduce_u32(SegmentStep(11u, 3u, 1u, 5u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(99u, 1u, 4u, 4u, 10u))
@buffer(nums, array(90u, 7u, 2u, 7u, 9u, 5u, 1u, 3u, 1u, 8u, 55u))
@buffer(data, 7u, 77u)
@expects(true)
@setup(row_5, 2, 2, 1)
fn test_rows_5(lane: u32) -> bool {
    let expected = array(7u, 1u, 0u, 0xffffffffu, 9u, 4u, 77u);
    for(var i = 0u; i < 7u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

@buffer(offsets, array(0u, 2051u))
@buffer(floats, 2051u, 0x3f800000u)
@buffer(data, 2u, 77u)
@expects(true)
fn test_long_sum(ctx: WorkgroupContext) -> bool {
    segmented_reduce_f32(
        SegmentStep(2051u, 1u, 0u, 0u),
        &offsets,
        &floats,
        &data,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return bitcast<f32>(data[0]) == 2051.0;
}

@buffer(offsets, array(0u, 3u))
@buffer(signed_values, array(2u, 0xfffffffbu, 7u))
@buffer(data, 2u, 77u)
@expects(true)
fn test_signed_bounds(ctx: WorkgroupContext) -> bool {
    segmented_reduce_i32(
        SegmentStep(3u, 1u, 0u, 3u),
        &offsets,
        &signed_values,
        &data,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return bitcast<i32>(data[0]) == -5i && data[1] == 7u;
}

@buffer(offsets, array(0u, 2u, 2u))
@buffer(nums, array(0xffffffffu, 1u))
@buffer(data, 4u, 77u)
@expects(true)
@setup(row_wrap, 2, 1, 1)
fn test_wrap(lane: u32) -> bool {
    return data[0] == 0u && data[2] == 0u;
}

fn row_wrap(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_reduce_u32(SegmentStep(2u, 2u, 0u, 0u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(1u, 2051u))
@buffer(floats, 2051u, 0x3f800000u)
@buffer(data, 2u, 77u)
@expects(true)
fn test_long_tie(ctx: WorkgroupContext) -> bool {
    segmented_reduce_f32(
        SegmentStep(2051u, 1u, 0u, 5u),
        &offsets,
        &floats,
        &data,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return bitcast<f32>(data[0]) == 1.0 && data[1] == 1u;
}

@buffer(offsets, array(1u, 4u))
@buffer(signed_values, array(0xfffffff0u, 2u, 0xfffffffbu, 0xfffffffbu))
@buffer(data, 2u, 77u)
@expects(true)
fn test_signed_argmin(ctx: WorkgroupContext) -> bool {
    segmented_reduce_i32(
        SegmentStep(4u, 1u, 0u, 4u),
        &offsets,
        &signed_values,
        &data,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return bitcast<i32>(data[0]) == -5i && data[1] == 2u;
}

@group(1) @binding(5)
var<storage, read_write> out_f: array<f32>;
@group(1) @binding(6)
var<storage, read_write> out_i: array<i32>;

fn scan_rows_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_scan_u32(SegmentStep(8u, 3u, 1u, 0u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(888u, 1u, 4u, 4u, 7u))
@buffer(nums, array(0u, 7u, 2u, 5u, 1u, 8u, 3u, 0u))
@buffer(data, 8u, 99u)
@expects(true)
@setup(scan_rows_0, 2, 2, 1)
fn test_scan_rows_0(lane: u32) -> bool {
    let expected = array(99u, 7u, 9u, 14u, 1u, 9u, 12u, 99u);
    for(var i = 0u; i < 8u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn scan_rows_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_scan_u32(SegmentStep(8u, 3u, 1u, 1u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(888u, 1u, 4u, 4u, 7u))
@buffer(nums, array(0u, 7u, 2u, 5u, 1u, 8u, 3u, 0u))
@buffer(data, 8u, 99u)
@expects(true)
@setup(scan_rows_1, 2, 2, 1)
fn test_scan_rows_1(lane: u32) -> bool {
    let expected = array(99u, 7u, 2u, 2u, 1u, 1u, 1u, 99u);
    for(var i = 0u; i < 8u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn scan_rows_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_scan_u32(SegmentStep(8u, 3u, 1u, 2u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(888u, 1u, 4u, 4u, 7u))
@buffer(nums, array(0u, 7u, 2u, 5u, 1u, 8u, 3u, 0u))
@buffer(data, 8u, 99u)
@expects(true)
@setup(scan_rows_2, 2, 2, 1)
fn test_scan_rows_2(lane: u32) -> bool {
    let expected = array(99u, 7u, 7u, 7u, 1u, 8u, 8u, 99u);
    for(var i = 0u; i < 8u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn scan_rows_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_scan_u32(SegmentStep(8u, 3u, 1u, 3u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(888u, 1u, 4u, 4u, 7u))
@buffer(nums, array(0u, 7u, 2u, 5u, 1u, 8u, 3u, 0u))
@buffer(data, 8u, 99u)
@expects(true)
@setup(scan_rows_3, 2, 2, 1)
fn test_scan_rows_3(lane: u32) -> bool {
    let expected = array(99u, 0u, 7u, 9u, 0u, 1u, 9u, 99u);
    for(var i = 0u; i < 8u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn scan_rows_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_scan_u32(SegmentStep(8u, 3u, 1u, 4u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(888u, 1u, 4u, 4u, 7u))
@buffer(nums, array(0u, 7u, 2u, 5u, 1u, 8u, 3u, 0u))
@buffer(data, 8u, 99u)
@expects(true)
@setup(scan_rows_4, 2, 2, 1)
fn test_scan_rows_4(lane: u32) -> bool {
    let expected = array(99u, 0xffffffffu, 7u, 2u, 0xffffffffu, 1u, 1u, 99u);
    for(var i = 0u; i < 8u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn scan_rows_5(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    segmented_scan_u32(SegmentStep(8u, 3u, 1u, 5u), &offsets, &nums, &data, id, grid, ctx);
}

@buffer(offsets, array(888u, 1u, 4u, 4u, 7u))
@buffer(nums, array(0u, 7u, 2u, 5u, 1u, 8u, 3u, 0u))
@buffer(data, 8u, 99u)
@expects(true)
@setup(scan_rows_5, 2, 2, 1)
fn test_scan_rows_5(lane: u32) -> bool {
    let expected = array(99u, 0u, 7u, 7u, 0u, 1u, 8u, 99u);
    for(var i = 0u; i < 8u; i++) {
        if data[i] != expected[i] {
            return false;
        }
    }
    return true;
}

@buffer(offsets, array(0u, 2051u))
@buffer(floats, 2051u, 0x3f800000u)
@buffer(out_f, 2051u, 0u)
@expects(true)
fn test_scan_tiles(ctx: WorkgroupContext) -> bool {
    segmented_scan_f32(
        SegmentStep(2051u, 1u, 0u, 3u),
        &offsets,
        &floats,
        &out_f,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    for(var i = ctx.index; i < 2051u; i += WORKGROUP_SIZE) {
        if out_f[i] != f32(i) {
            return false;
        }
    }
    return true;
}

@buffer(offsets, array(0u, 3u))
@buffer(signed_values, array(0x7fffffffu, 1u, 0xffffffffu))
@buffer(out_i, 3u, 0u)
@expects(true)
fn test_scan_wrap(ctx: WorkgroupContext) -> bool {
    segmented_scan_i32(
        SegmentStep(3u, 1u, 0u, 0u),
        &offsets,
        &signed_values,
        &out_i,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return out_i[0] == 2147483647 && out_i[1] == -2147483648 && out_i[2] == 2147483647;
}

@group(1) @binding(7)
var<storage, read_write> seed_i: array<u32>;
fn seed_extreme(lane: u32) {
    if lane == 0u {
        seed_i[0] = 0xfffffffbu;
        seed_i[1] = 17u;
    }
}

@buffer(offsets, array(0u, 2051u))
@buffer(seed_i, 2051u, 3u)
@buffer(out_i, 2051u, 0u)
@buffer_view(signed_values, seed_i)
@expects(true)
@setup(seed_extreme)
fn test_extreme_carry_1(ctx: WorkgroupContext) -> bool {
    segmented_scan_i32(
        SegmentStep(2051u, 1u, 0u, 1u),
        &offsets,
        &signed_values,
        &out_i,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return out_i[0] == -5i && out_i[2050] == -5i;
}

@buffer(offsets, array(0u, 2051u))
@buffer(seed_i, 2051u, 3u)
@buffer(out_i, 2051u, 0u)
@buffer_view(signed_values, seed_i)
@expects(true)
@setup(seed_extreme)
fn test_extreme_carry_2(ctx: WorkgroupContext) -> bool {
    segmented_scan_i32(
        SegmentStep(2051u, 1u, 0u, 2u),
        &offsets,
        &signed_values,
        &out_i,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return out_i[0] == -5i && out_i[2050] == 17i;
}

@buffer(offsets, array(0u, 2051u))
@buffer(seed_i, 2051u, 3u)
@buffer(out_i, 2051u, 0u)
@buffer_view(signed_values, seed_i)
@expects(true)
@setup(seed_extreme)
fn test_extreme_carry_4(ctx: WorkgroupContext) -> bool {
    segmented_scan_i32(
        SegmentStep(2051u, 1u, 0u, 4u),
        &offsets,
        &signed_values,
        &out_i,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return out_i[0] == 2147483647 && out_i[2050] == -5i;
}

@buffer(offsets, array(0u, 2051u))
@buffer(seed_i, 2051u, 3u)
@buffer(out_i, 2051u, 0u)
@buffer_view(signed_values, seed_i)
@expects(true)
@setup(seed_extreme)
fn test_extreme_carry_5(ctx: WorkgroupContext) -> bool {
    segmented_scan_i32(
        SegmentStep(2051u, 1u, 0u, 5u),
        &offsets,
        &signed_values,
        &out_i,
        vec3u(),
        vec3u(1),
        ctx,
    );
    storageBarrier();
    return out_i[0] == -2147483648 && out_i[2050] == 17i;
}
